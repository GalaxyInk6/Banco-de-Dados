import mysql.connector
from mysql.connector import Error


def conectar_e_consultar(id_cliente: int = 1) -> None:
    conexao = None
    cursor = None
    try:
        conexao = mysql.connector.connect(
            host="localhost",
            database="aula_ecommerce",
            user="app_ecommerce",
            password="SenhaForteApp123!",
        )

        if conexao.is_connected():
            print("Conectado ao MySQL com sucesso!")
            cursor = conexao.cursor()

            cursor.execute("SELECT VERSION()")
            versao = cursor.fetchone()
            print("Versão do MySQL:", versao[0])

            cursor.callproc("sp_listar_pedidos_cliente", [id_cliente])

            print(f"\nPedidos do cliente {id_cliente}:")
            for resultado in cursor.stored_results():
                linhas = resultado.fetchall()
                if not linhas:
                    print("Nenhum pedido encontrado para este cliente.")
                for id_pedido, data_pedido, status, total in linhas:
                    print(
                        f"Pedido #{id_pedido} | Data: {data_pedido} | "
                        f"Status: {status} | Total: R$ {total:.2f}"
                    )

    except Error as e:
        print("Erro ao conectar ou executar comandos:", e)

    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()
            print("Conexão encerrada.")


if __name__ == "__main__":
    conectar_e_consultar(id_cliente=1)
