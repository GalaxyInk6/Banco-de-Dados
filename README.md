# Projeto E-commerce — MySQL e Backend Python -

Estrutura de banco de dados relacional no MySQL integrada a um backend em Python, contemplando integridade, views, funções, procedures, controle de acesso (usuários, privilégios e roles) e gestão via GitHub.

Alunos: Arthur Alexandre Lima de Oliveira

## MySQL

1. `sql/01_estrutura_e_views.sql` — o banco `aula_ecommerce`, tabelas com restrições de integridade e views.
2. `sql/02_funcoes_e_procedures.sql` — funções e procedures de regra de negócio.
3. `sql/03_seguranca_usuarios_roles.sql` — usuários, princípio do menor privilégio e roles.

## Execução do Backend em Python

1. conector oficial:
   ```bash
   pip install mysql-connector-python
   ```
2. Execute o script:
   ```bash
   python backend/conexao_ecommerce.py
   ```
