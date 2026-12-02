# Persistência de personagem e migração futura para PostgreSQL

A sessão depende de `CharacterRepository.load_progress(slot)` e `save_progress(slot, data)`. O adaptador ativo `progress_store.gd` grava ConfigFile com substituição do arquivo por renomeação. O servidor usa o hash da credencial vinculada ao endereço da sessão como nome do arquivo. O solo usa o hash da chave local. Saves sem versão pertencem ao formato 1. A versão 2 mantém os campos existentes e acrescenta diário, XP acumulado, build, stacks, equipamentos e aprendizagem. A recuperação criptografada continua usando os mesmos campos de identidade. A migração de arquivos é unidirecional. Guarde uma cópia do diretório anterior para voltar à 0.5.0. O gravador da 0.5.0 descarta campos de progresso introduzidos nesta fase ao regravar arquivos novos.

Quando a escrita falha, a sessão mantém a última cópia pendente em memória, inclusive após desconexão. Uma reconexão ao mesmo processo lê essa cópia até que a gravação seja concluída. A garantia de recuperação após reinício depende de uma gravação bem-sucedida. Use um escritor por diretório de progresso. Arquivos de versão desconhecida são preservados.

O conversor `progress_document.gd` prepara um envelope JSON com `schema` e `progress`. Vetores de vazão e inventário legado viram arrays. O decodificador recompõe os tipos Godot e valida as relações entre vazão, conclusão e talento. A regressão cobre arquivos legados, conversão JSON e a reabertura de versões suportadas.

## Implantar o adaptador em uma fase futura

1. Atribua um identificador permanente a cada mundo e registre o diretório de origem. Separe solo e servidor. Preserve o hash do slot e o escopo que o gera. A conta central, quando existir, precisará de seu próprio vínculo.
2. Valide cópias dos arquivos CFG pelo carregador atual. Converta com `ProgressDocument.encode()` e importe no esquema inicial. Use `(realm_id, slot_hash)` como chave. Uma importação pode inserir somente chaves ausentes e relatar os conflitos para conciliação.
3. Implemente o adaptador servidor com consultas parametrizadas e escritas transacionais. Use `revision` para condicionar atualizações ao estado lido e resolver conflitos de escritores. Carregamento e escrita precisam sair da thread de simulação antes de conectar o jogo a um banco remoto.
4. Compare contagem de slots e estados decodificados. Faça o ensaio de reconexão. Na janela de migração, pause as escritas do adaptador antigo, retenha uma cópia dos arquivos e troque o repositório. Teste restauração e rollback com os mesmos personagens antes do uso com jogadores.

A entrega inclui o contrato, o conversor e a DDL inicial. A execução do SQL, o driver, a migração de arquivos reais e a operação do serviço dependem de uma instalação futura de PostgreSQL. [DDL inicial](../persistence/postgres/001_character_progress.sql)
