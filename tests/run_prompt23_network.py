"""Runs the real Godot server and clients through a localhost UDP impairment relay."""
import argparse
import asyncio
import json
import os
from pathlib import Path
import random
import re
import tempfile


class Relay(asyncio.DatagramProtocol):
    def __init__(self, options):
        self.options = options
        self.random = random.Random(options.seed)
        self.peers = {}
        self.counts = {
            direction: {"received": 0, "delivered": 0, "dropped": 0}
            for direction in ("to_server", "to_client")
        }

    def connection_made(self, transport):
        self.downstream = transport

    def datagram_received(self, packet, client):
        if client not in self.peers:
            upstream = Upstream(self, client)
            self.peers[client] = upstream
            asyncio.create_task(upstream.connect())
        self.peers[client].send(packet)

    def route(self, direction, packet, send):
        counts = self.counts[direction]
        counts["received"] += 1
        if self.random.random() < self.options.loss:
            counts["dropped"] += 1
            return
        delay = max(0, self.options.ms + self.random.uniform(-self.options.jitter, self.options.jitter))

        def deliver():
            send(packet)
            counts["delivered"] += 1

        asyncio.get_running_loop().call_later(delay / 1000, deliver)

    def close(self):
        self.downstream.close()
        for peer in self.peers.values():
            if peer.transport is not None:
                peer.transport.close()


class Upstream(asyncio.DatagramProtocol):
    def __init__(self, relay, client):
        self.relay = relay
        self.client = client
        self.transport = None
        self.pending = []

    async def connect(self):
        await asyncio.get_running_loop().create_datagram_endpoint(
            lambda: self, remote_addr=("127.0.0.1", self.relay.options.server_port)
        )

    def connection_made(self, transport):
        self.transport = transport
        for packet in self.pending:
            self.send(packet)
        self.pending.clear()

    def send(self, packet):
        if self.transport is None:
            self.pending.append(packet)
        else:
            self.relay.route("to_server", packet, self.transport.sendto)

    def datagram_received(self, packet, _server):
        self.relay.route("to_client", packet, lambda value: self.relay.downstream.sendto(value, self.client))


async def wait_for(predicate, timeout, reason):
    stop = asyncio.get_running_loop().time() + timeout
    while not predicate():
        if asyncio.get_running_loop().time() >= stop:
            raise RuntimeError(reason)
        await asyncio.sleep(.075)


async def execute(options, fixture):
    output = options.output.absolute()
    output.mkdir(parents=True, exist_ok=True)
    game = ["godot", "--headless", "--max-fps", "60", "--path", ".",
            "--script", "tests/prompt23_network_conditions.gd", "--", f"--fixture={fixture}"]
    launched = {}
    relay = None
    environments = {
        **os.environ,
        "XDG_CONFIG_HOME": str(fixture / "config"),
        "XDG_DATA_HOME": str(fixture / "data"),
        "XDG_CACHE_HOME": str(fixture / "cache"),
    }

    async def start(label, args):
        log = output / f"{label}.log"
        with log.open("w") as stream:
            process = await asyncio.create_subprocess_exec(
                *game, *args, env=environments, stdout=stream, stderr=asyncio.subprocess.STDOUT
            )
        launched[label] = process, log
        return process, log

    def validate(label):
        process, log = launched[label]
        text = log.read_text()
        if (label != "servidor" and process.returncode != 0) or re.search(r"^FAIL:|SCRIPT ERROR:|^ERROR:", text, re.MULTILINE):
            raise RuntimeError(f"{label} falhou. Consulte {log}.")

    async def wait_marker(marker, label, timeout=30):
        path = fixture / f"{marker}.json"
        await wait_for(
            lambda: path.exists() or launched[label][0].returncode is not None,
            timeout,
            f"Tempo esgotado em {marker}.",
        )
        if not path.exists():
            validate(label)
            raise RuntimeError(f"{label} terminou antes de {marker}.")

    def read(key):
        return json.loads((fixture / f"{key}.json").read_text())

    summary = {"one_way_ms": options.ms, "jitter_ms": options.jitter, "loss_probability": options.loss, "seed": options.seed}
    try:
        host, server_log = await start("servidor", [
            "--server", f"--port={options.server_port}", f"--save-dir={fixture / 'progress'}"
        ])
        await wait_for(lambda: "servidor ENet ouvindo" in server_log.read_text() or host.returncode is not None,
                       15, "Servidor não iniciou.")
        validate("servidor")
        relay = Relay(options)
        await asyncio.get_running_loop().create_datagram_endpoint(
            lambda: relay, local_addr=("127.0.0.1", options.port)
        )
        join = ["--join", f"--port={options.port}"]
        primary, _ = await start("principal", join + ["--role=principal"])
        await wait_marker("primeiro", "principal")
        observer, _ = await start("observador", join + ["--role=observador"])
        await asyncio.wait_for(observer.wait(), 45)
        validate("observador")
        await wait_marker("principal-isolado", "principal")
        returning, _ = await start("retorno", join + ["--role=retorno"])
        await asyncio.wait_for(asyncio.gather(primary.wait(), returning.wait()), 30)
        for label in launched:
            validate(label)
        a, b = read("principal-disparo"), read("observador-disparo")
        geometry = [read("principal-area"), read("observador-area")]
        comparable = ("flight", "start", "end")
        summary.update({"projectile": {key: a[key] for key in comparable},
                        "geometry": geometry[0], "climate_samples": [a, b],
                        "rejoined": read("retorno-arranjado")})
        if any(a[key] != b[key] for key in comparable) or geometry[0] != geometry[1]:
            raise RuntimeError("Clientes divergiram no trajeto ou na geometria autoritativa.")
        same_slot = int(a["clock"] // 180) == int(b["clock"] // 180)
        if abs(a["clock_offset"] - b["clock_offset"]) >= .6 or (same_slot and a["weather"] != b["weather"]):
            raise RuntimeError("Clientes divergiram no relógio ou no clima reproduzido.")
        summary["status"] = "passou"
    except (RuntimeError, asyncio.TimeoutError) as error:
        summary.update({"status": "falhou", "detail": str(error)})
    finally:
        for process, _ in launched.values():
            if process.returncode is None:
                process.terminate()
        await asyncio.gather(*(process.wait() for process, _ in launched.values()))
        if relay is not None:
            summary["packets"] = relay.counts
            relay.close()
        (output / "resultado.json").write_text(json.dumps(summary, ensure_ascii=False, indent=2) + "\n")
        print(json.dumps(summary, ensure_ascii=False, indent=2))
    return summary["status"] != "passou"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--server-port", type=int, required=True)
    parser.add_argument("--port", type=int, required=True)
    parser.add_argument("--ms", type=float, default=90)
    parser.add_argument("--jitter", type=float, default=15)
    parser.add_argument("--loss", type=float, default=.04)
    parser.add_argument("--seed", type=int, default=23)
    options = parser.parse_args()
    if not (0 <= options.loss <= 1 and options.ms >= 0 and options.jitter >= 0 and options.port != options.server_port):
        parser.error("perfil de rede inválido")
    with tempfile.TemporaryDirectory(prefix="nexoria-network-") as scratch:
        return asyncio.run(execute(options, Path(scratch)))


if __name__ == "__main__":
    raise SystemExit(main())
