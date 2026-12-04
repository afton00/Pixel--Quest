# Clima e relógio

A amostragem regional usa o relógio comum de solo ou o epoch recebido do servidor. A decisão de abrigo mantém a amostragem original. A renderização interpola chuva, vento e neblina na região atual. Mudança de região, salto de horário ou retrocesso no relógio reinicializam a interpolação. A quantidade de instâncias nos lotes de clima acompanha o perfil, e o vento alimenta os detalhes secundários do jogador.

O laboratório controla hora e clima sem alterar a evolução do mundo principal. A demonstração fixa o horário para registrar chuva, vento e noite em um destino real. [Controlador](../world/regional_weather.gd) · [Ensaios](../tests/regional_weather_05.gd)
