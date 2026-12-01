# Projeto E-commerce — MySQL e Backend Python

Estrutura de banco de dados relacional no MySQL integrada a um backend em Python, contemplando restrições de integridade, views, funções, procedures, controle de acesso (usuários, privilégios e roles) e gestão via GitHub.

**Aluno:** Arthur Alexandre Lima de Oliveira

## Estrutura do Repositório

* `banco_ecommerce_completo.sql` — Script completo com a criação do banco `aula_ecommerce`, tabelas, views, funções, procedures, usuários, permissões e roles.
* `backend/conexao_ecommerce.py` — Script em Python que conecta ao MySQL com o usuário `app_ecommerce` e executa a procedure de consulta de pedidos.
* `.gitignore` — Ignora arquivos temporários do Python, credenciais locais e pastas de ambiente/IDE.

## Etapas de execução no MySQL

1. Abra o **MySQL Workbench** conectado como `root`.
2. Abra o arquivo `banco_ecommerce_completo.sql`.
3. Execute o script completo para criar o banco `aula_ecommerce` e todas as suas estruturas, permissões.

## Execução do Backend em Python

1. Instale o conector oficial do MySQL:
   ```bash
   pip install mysql-connector-python

## - Bash - 

* 'python backend/conexao_ecommerce.py'
