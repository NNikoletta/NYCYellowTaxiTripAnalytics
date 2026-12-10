import logging
from pathlib import Path

import requests
from tqdm import tqdm

from nyc_yellow_taxi_trip.config import raw_data_dir
from nyc_yellow_taxi_trip.utils import ensure_dir

logger = logging.getLogger(__name__)


def download_tlc_data(trip_type: str, year: int, month: int, output_dir: Path) -> None:
    """
    Downloads a specific NYC TLC trip parquet file.

    Parameters:
        trip_type (str): 'yellow', 'green', 'fhv', or 'hvfhv'
        year (int): year (e.g., 2025)
        month (int): month (e.g., 12)
        output_dir (str): destination folder for the downloaded files
    """

    filename = f"{trip_type}_tripdata_{year}-{month:02d}.parquet"
    url = f"https://d37ci6vzurychx.cloudfront.net/trip-data/{filename}"

    download_file(url, output_dir / filename)


def download_lookup_csv(output_dir: Path) -> None:
    url = "https://d37ci6vzurychx.cloudfront.net/misc/taxi_zone_lookup.csv"
    filename = "taxi_zone_lookup.csv"
    download_file(url, output_dir / filename)


def download_file(url: str, destination: Path) -> None:
    ensure_dir(destination.parent)

    if destination.is_file():
        logger.info(
            f"'File already exists and will not be overwritten. Skipping download: {destination}"
        )
        return

    partial_path = destination.with_name(destination.name + ".part")

    try:
        with requests.get(url, stream=True, timeout=(10, 120)) as response:
            response.raise_for_status()

            content_length = response.headers.get("content-length")
            expected_size = int(content_length) if content_length is not None else None
            downloaded_size = 0

            with (
                open(partial_path, "wb") as file,
                tqdm(
                    total=expected_size, unit="B", unit_scale=True, desc=destination.name
                ) as progressbar,
            ):
                for chunk in response.iter_content(chunk_size=1024 * 1024):
                    if not chunk:
                        continue

                    file.write(chunk)
                    downloaded_size += len(chunk)
                    progressbar.update(len(chunk))

            # iter_content decodes compressed HTTP responses, whose
            # Content-Length may describe the encoded size instead.

            content_encoding = response.headers.get("Content-Encoding", "identity").lower()

            if (
                expected_size is not None
                and content_encoding == "identity"
                and downloaded_size != expected_size
            ):
                raise ValueError(
                    f"Download size mismatch for {destination.name}:"
                    f"Expected {expected_size} but got {downloaded_size} instead."
                )

            if downloaded_size == 0:
                raise ValueError(f"Downloaded file is empty: {destination.name}")

        partial_path.replace(destination)
        logger.info(f"Download completed: {destination.name}")
    except Exception:
        partial_path.unlink(missing_ok=True)
        raise


def download_data() -> None:
    download_tlc_data(trip_type="yellow", year=2025, month=1, output_dir=raw_data_dir)
    download_lookup_csv(output_dir=raw_data_dir)
