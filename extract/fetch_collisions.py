import requests
import pandas as pd


# API endpoints for NYC Motor Vehicle Collisions
CRASH_COLLISION_ID = 'h9gi-nx95'
CRASH_VEHICLE_ID = 'bm4k-52h4'
CRASH_PERSONS_ID = 'f55k-p6yu'

# Local CSV File paths
CRASHES_PATH = 'data/raw/data_raw_collisions.csv'
VEHICLES_PATH = 'data/raw/data_raw_vehicles.csv'
PERSONS_PATH = 'data/raw/data_raw_persons.csv'

# MAX LIMIT
MAX_LIMIT=10000000

#fetch data from NYC Open Data API on all crashes for 2024
def fetch_data(id, name, limit, path):
    print(f"Fetching {name} from NYC Open Data...")
    url = (
        f"https://data.cityofnewyork.us/resource/{id}.json"
        f"?$limit={limit}"
        f"&$where=crash_date >= '2024-01-01T00:00:00' AND crash_date < '2025-01-01T00:00:00'"
    )
    resp = requests.get(url)
    resp.raise_for_status()
    df = pd.DataFrame(resp.json())

    print("Printing dataframe: ")
    print(df)

    # Save the DataFrame to a local CSV file
    df.to_csv(path)

if __name__ == "__main__":
    fetch_data(CRASH_COLLISION_ID, "Crashes", MAX_LIMIT, CRASHES_PATH)
    fetch_data(CRASH_VEHICLE_ID, "Vehicles", MAX_LIMIT, VEHICLES_PATH)
    fetch_data(CRASH_PERSONS_ID, "Persons", MAX_LIMIT, PERSONS_PATH)