import pandas as pd
import os

# folder containing excel files
input_folder = r"/home/william_admin/William's Files/DBT/dbt-upsert-update-logic/Source-files"

# folder where csv files will be saved
output_folder = r"/home/william_admin/William's Files/DBT/dbt-upsert-update-logic/dbt_project/crm_confirmation/seeds"

os.makedirs(output_folder, exist_ok=True)

for file in os.listdir(input_folder):
    if file.endswith(".xlsx"):
        excel_path = os.path.join(input_folder, file)

        # read excel
        df = pd.read_excel(excel_path)

        # create csv name
        csv_name = file.replace(".xlsx", ".csv")
        csv_path = os.path.join(output_folder, csv_name)

        # save csv
        df.to_csv(csv_path, index=False)

        print(f"Converted {file} → {csv_name}")

print("All files converted successfully.")