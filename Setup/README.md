# SYNC_PhoneFX の配布パッケージ

利用者向けのインストールと使い方は [プロジェクトの README](../README.md) を参照してください。

## 配布ZIPの作成

1. `SYNC_PhoneFX.catalog.json` の末尾に配布するバージョンと公開日を登録します。
2. `xxhsum.exe` を PATH または `Win64\Dependencies\xxHash-0.8.4\` に置きます。オプション `-XxhsumPath` でも指定できます。[xxHash v0.8.4](https://github.com/Cyan4973/xxHash/releases/tag/v0.8.4)
3. `make_release_zip.bat` を実行します。収録する AUF2 の既定の場所は `Win64\Release` です。フォルダーは `-ReleaseDirectory` で指定できます。
4. 該当するタグの GitHub Release に `SYNC_PhoneFX.zip` と `SYNC_PhoneFX.catalog.json` を添付します。

バッチは配布ZIPを作成し、ZIPに収録したAUF2のXXH3-128をカタログへ記録します。ZIPにはプラグイン、利用ガイド、プレビュー、ライセンス本文と使用コンポーネントの表示を収録します。
