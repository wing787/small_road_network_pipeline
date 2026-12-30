"""s3io.py のテスト: 純粋な関数 + 偽物の S3 クライアントで I/O の受け渡しを確かめる。"""

from __future__ import annotations

from pathlib import Path
from typing import Any

import pytest

from roadnet.s3io import download_zips, list_keys, output_key, select_zip_keys, upload_files

# --- 偽物の S3 クライアント（AWS にはつながない） --------------------------


class FakePaginator:
    def __init__(self, pages: list[dict[str, Any]]) -> None:
        self.pages = pages

    def paginate(self, **kwargs: Any) -> list[dict[str, Any]]:
        self.kwargs = kwargs  # どのバケット・接頭辞で呼ばれたかを記録
        return self.pages


class FakeS3:
    def __init__(self, pages: list[dict[str, Any]]) -> None:
        self.paginator = FakePaginator(pages)
        self.downloads: list[tuple[str, str, str]] = []
        self.uploads: list[tuple[str, str, str]] = []

    def get_paginator(self, name: str) -> FakePaginator:
        assert name == "list_objects_v2"
        return self.paginator

    def download_file(self, bucket: str, key: str, filename: str) -> None:
        self.downloads.append((bucket, key, filename))  # 呼ばれた引数を記録するだけ

    def upload_file(self, filename: str, bucket: str, key: str) -> None:
        self.uploads.append((filename, bucket, key))  # 本物と同じ順番の引数を記録


# --- 純粋な関数 ---------------------------------------------------------------


def test_select_zip_keys_keeps_only_zips_sorted() -> None:
    keys = ["raw/b.zip", "raw/", "raw/a.zip", "raw/readme.txt", "raw/backup_zip"]
    assert select_zip_keys(keys) == ["raw/a.zip", "raw/b.zip"]


@pytest.mark.parametrize("prefix", ["output", "output/"])
def test_output_key_ignores_trailing_slash(prefix: str) -> None:
    assert output_key(prefix, "91dde15", "roads_all.parquet") == "output/91dde15/roads_all.parquet"


# --- I/O の関数 ---------------------------------------------------------------


def test_list_keys_reads_every_page() -> None:
    pages = [
        {"Contents": [{"Key": "raw/a.zip"}]},
        {},  # 中身が無いページ（Contents が無い）
        {"Contents": [{"Key": "raw/b.zip"}]},
    ]
    s3 = FakeS3(pages)
    assert list_keys(s3, "bucket", "raw/") == ["raw/a.zip", "raw/b.zip"]
    assert s3.paginator.kwargs == {"Bucket": "bucket", "Prefix": "raw/"}


def test_download_zips_saves_by_filename(tmp_path: Path) -> None:
    s3 = FakeS3([{"Contents": [{"Key": "raw/N13-24_5339_GEOJSON.zip"}, {"Key": "raw/notes.txt"}]}])
    paths = download_zips(s3, "bucket", "raw/", tmp_path / "raw")

    expected = tmp_path / "raw" / "N13-24_5339_GEOJSON.zip"
    assert paths == [expected]
    assert s3.downloads == [("bucket", "raw/N13-24_5339_GEOJSON.zip", str(expected))]


def test_upload_files_puts_under_run_id(tmp_path: Path) -> None:
    files = [tmp_path / "roads_all.parquet", tmp_path / "roads_all.fgb"]
    s3 = FakeS3([])
    keys = upload_files(s3, "bucket", "output/", "91dde15", files)

    assert keys == ["output/91dde15/roads_all.parquet", "output/91dde15/roads_all.fgb"]
    assert s3.uploads[0] == (str(files[0]), "bucket", "output/91dde15/roads_all.parquet")
