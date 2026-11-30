# Projeto E-commerce — MySQL e Backend Python

Estrutura de banco de dados relacional no MySQL integrada a um backend em Python, contemplando integridade, views, funções, procedures, controle de acesso (usuários, privilégios e roles) e gestão via GitHub.

## Ordem de Execução no MySQL

Execute os scripts na ordem numérica (conectado como `root` para criação e administração):

1. `sql/01_estrutura_e_views.sql` — Cria o banco `aula_ecommerce`, tabelas com restrições de integridade e views.
2. `sql/02_funcoes_e_procedures.sql` — Cria as funções e procedures de regra de negócio.
3. `sql/03_seguranca_usuarios_roles.sql` — Cria os usuários, aplica o princípio do menor privilégio e configura roles.

*(Dica: Se preferir rodar tudo de uma única vez no MySQL Workbench, utilize o arquivo `banco_ecommerce_completo.sql` que acompanha a entrega).*

## Execução do Backend em Python

1. Instale o conector oficial:
   ```bash
   pip install mysql-connector-python
   ```
2. Execute o script:
   ```bash
   python backend/conexao_ecommerce.py
   ```
