import os
import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import create_engine

load_dotenv()
engine = create_engine(os.getenv("DATABASE_URL"))

files = {
    "raw_inspections": "data/raw/inspections.csv",
    "raw_violations": "data/raw/violations.csv",
}

for table, path in files.items():
    try:
        df = pd.read_csv(path, dtype=str)
    except UnicodeDecodeError:
        df = pd.read_csv(path, dtype=str, encoding="cp1252")
        print(f"{path}: not UTF-8, read as Windows-1252")
    df.columns = (
        df.columns.str.strip()
        .str.lower()
        .str.replace(r"[^a-z0-9]+", "_", regex=True)
        .str.strip("_")
    )
    df.to_sql(table, engine, if_exists="replace", index=False)
    print(f"{table}: {len(df):,} rows, columns: {list(df.columns)}")