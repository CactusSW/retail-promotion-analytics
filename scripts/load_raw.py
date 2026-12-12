import sys
from contextlib import closing
from getpass import getpass
from pathlib import Path

import psycopg2
from psycopg2 import sql


EXPECTED_ROWS = {
    "campaign_desc": 30,
    "campaign_table": 7208,
    "causal_data": 36786524,
    "coupon": 124548,
    "coupon_redempt": 2318,
    "hh_demographic": 801,
    "product": 92353,
    "transaction_data": 2595732,
}


def main():
    raw_dir = Path(__file__).resolve().parents[1] / "data" / "raw"
    operation = "Подключение к retail_analytics"

    try:
        connection = psycopg2.connect(
            host="localhost",
            port=5432,
            dbname="retail_analytics",
            user="postgres",
            password=getpass("Пароль PostgreSQL: "),
        )
        with closing(connection):
            for table_name, expected_rows in EXPECTED_ROWS.items():
                operation = f"raw.{table_name}"
                table = sql.Identifier("raw", table_name)
                count_query = sql.SQL("SELECT COUNT(*) FROM {}").format(table)

                with connection, connection.cursor() as cursor:
                    cursor.execute(count_query)
                    row_count = cursor.fetchone()[0]

                    if row_count == expected_rows:
                        status = "пропущена, уже загружена"
                    elif row_count != 0:
                        raise RuntimeError(
                            f"в таблице {row_count} записей, ожидалось {expected_rows}"
                        )
                    else:
                        csv_path = raw_dir / f"{table_name}.csv"
                        copy_query = sql.SQL(
                            "COPY {} FROM STDIN WITH (FORMAT CSV, HEADER TRUE, ENCODING 'UTF8')"
                        ).format(table)

                        print(f"{operation}: загрузка CSV", flush=True)
                        with csv_path.open("rb") as csv_file:
                            cursor.copy_expert(copy_query.as_string(cursor), csv_file)

                        cursor.execute(count_query)
                        row_count = cursor.fetchone()[0]
                        if row_count != expected_rows:
                            raise RuntimeError(
                                f"после COPY получено {row_count} записей, ожидалось {expected_rows}"
                            )
                        status = "загружена"

                print(f"{operation}: {status} ({row_count} записей)", flush=True)
    except (psycopg2.Error, OSError, RuntimeError, EOFError, KeyboardInterrupt) as error:
        reason = str(error).strip() or type(error).__name__
        print(f"{operation}: ошибка — {reason}", file=sys.stderr)
        return 1

    return 0


if __name__ == "__main__":
    sys.exit(main())
