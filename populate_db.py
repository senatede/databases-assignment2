import mysql.connector
from faker import Faker
import random
from datetime import datetime


DB_CONFIG = {
    'user': 'root',
    'password': 'MySQL_Student123',
    'host': '127.0.0.1',
    'database': 'MUSICDATASET'
}
BATCH_SIZE = 10000
NUM_USERS = 1_000_000
NUM_TRACKS = 1_000_000
NUM_HISTORY = 10_000_000

fake = Faker()

def populate_users(conn):
    print("Populating users...")
    cursor = conn.cursor()
    query = "INSERT INTO users (name, email, age, country) VALUES (%s, %s, %s, %s)"
    data = []
    for i in range(1, NUM_USERS + 1):
        data.append((
            fake.name(),
            fake.email(),
            random.randint(12, 70),
            fake.country()
        ))
        if i % BATCH_SIZE == 0:
            cursor.executemany(query, data)
            conn.commit()
            data = []
            print(f"  Inserted {i}/{NUM_USERS} users")
    if data:
        cursor.executemany(query, data)
        conn.commit()
    cursor.close()
    print("Users populated.")


def fake_artist():
    styles = [
        lambda: fake.first_name(),
        lambda: f"The {fake.word().capitalize()}s",
        lambda: f"{fake.word().capitalize()} {fake.word().capitalize()}",
        lambda: fake.company() + " Band"
    ]
    return random.choice(styles)()

def populate_tracks(conn):
    print("Populating tracks...")
    cursor = conn.cursor()
    query = "INSERT INTO tracks (title, artist, duration) VALUES (%s, %s, %s)"
    data = []

    for i in range(1, NUM_TRACKS - 1):
        data.append((
            fake.catch_phrase(),
            fake_artist(),
            random.randint(60, 400)
        ))
        if i % BATCH_SIZE == 0:
            cursor.executemany(query, data)
            conn.commit()
            data = []
            print(f"  Inserted {i}/{NUM_TRACKS} tracks")
    if data:
        cursor.executemany(query, data)
        conn.commit()
    cursor.close()
    print("Tracks populated.")

def populate_listen_history(conn):
    print("Populating listen_history...")
    cursor = conn.cursor()
    query = "INSERT INTO listen_history (user_id, track_id, listen_time, listen_date) VALUES (%s, %s, %s, %s)"
    data = []

    start_date = datetime(2018, 1, 1)
    end_date = datetime(2020, 12, 31)

    for i in range(NUM_HISTORY + 1):
        data.append((
            random.randint(1, NUM_USERS),
            random.randint(1, NUM_TRACKS),
            random.randint(10, 400),
            fake.date_time_between(start_date=start_date, end_date=end_date)
        ))
        if i % BATCH_SIZE == 0:
            cursor.executemany(query, data)
            conn.commit()
            data = []
            print(f"  Inserted {i}/{NUM_HISTORY} history records")
    if data:
        cursor.executemany(query, data)
        conn.commit()
    cursor.close()
    print("Listen_history populated.")

def main():
    conn = mysql.connector.connect(**DB_CONFIG)
    populate_users(conn)
    populate_tracks(conn)
    populate_listen_history(conn)
    conn.close()
    print("Database population complete.")

if __name__ == "__main__":
    main()