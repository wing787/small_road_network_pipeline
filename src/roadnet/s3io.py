"""I/O 層: S3 との受け渡し（raw の zip を取ってくる / 結果を上げる）。

S3 クライアントは引数で受け取る。ここでは作らないので、テストでは偽物を渡せる。
"""

from __future__ import annotations

import logging
from pathlib import Path, PurePosixPath
from typing import Any

logger = logging.getLogger(__name__)


# --- 純粋な関数（テストで中身を確かめる） ---------------------------------
def select_zip_keys(keys: list[str]) -> list[str]:
    """一覧から .zip のキーだけを選び、順序を安定させて返す。"""
    return sorted(k for k in keys if k.endswith(".zip"))


def output_key(prefix: str, run_id: str, filename: str) -> str:
    """出力先のキーを組み立てる（例: output/91dde15/roads_all.parquet）。"""
    return f"{prefix.removesuffix('/')}/{run_id}/{filename}"  # prefix の末尾の / に注意


# --- I/O（薄く保つ） --------------------------------------------------------
def list_keys(client: Any, bucket: str, prefix: str) -> list[str]:
    """prefix の下のキーをすべて返す（1,000 件を超えてもページをまたいで取る）。"""
    paginator = client.get_paginator("list_objects_v2")
    keys: list[str] = []
    for page in paginator.paginate(Bucket=bucket, Prefix=prefix):
        for obj in page.get("Contents", []):  # 0 件のページには Contents が無い
            keys.append(obj["Key"])
    return keys


def download_zips(client: Any, bucket: str, prefix: str, dest_dir: Path) -> list[Path]:
    """prefix の下の zip を dest_dir にダウンロードする。"""
    dest_dir.mkdir(parents=True, exist_ok=True)
    paths: list[Path] = []
    for key in select_zip_keys(list_keys(client, bucket, prefix)):
        dest = dest_dir / PurePosixPath(key).name  # キーからファイル名だけ取り出す
        client.download_file(bucket, key, str(dest))
        logger.info("s3: s3://%s/%s -> %s", bucket, key, dest)
        paths.append(dest)
    return paths


def upload_files(
    client: Any, bucket: str, prefix: str, run_id: str, paths: list[Path]
) -> list[str]:
    """ローカルのファイルを prefix/run_id/ の下にアップロードし、キーの一覧を返す。"""
    keys: list[str] = []
    for path in paths:
        key = output_key(prefix, run_id, path.name)
        client.upload_file(str(path), bucket, key)
        logger.info("s3: %s -> s3://%s/%s", path, bucket, key)
        keys.append(key)
    return keys
