from app.core.config import settings
from app.database.connection import engine

try:
    with engine.connect() as connection:
        connection.exec_driver_sql("SELECT 1")

    print(f"SUCCESS: {settings.DB_DRIVER.upper()} database connected!")

except Exception as e:
    print(f"DATABASE CONNECTION FAILED ({settings.DB_DRIVER})!")
    print(e)
