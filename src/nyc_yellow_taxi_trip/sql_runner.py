import logging
from pathlib import Path

from pyspark.sql import SparkSession

logger = logging.getLogger(__name__)

def run_sql_file(spark: SparkSession, path: Path) -> None:
    with open(path, encoding="utf-8") as f:
        sql_content = f.read()

    statements = [s.strip() for s in sql_content.split(";") if s.strip()]
    for query in statements:
        try:
            result = spark.sql(query)
            result.show()
        except Exception as e:
            logger.exception(f"Failed to run query: {query}")
            raise e