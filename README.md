# 音樂壓縮檔處理腳本

這個腳本可以自動處理包含音樂檔案的 ZIP 壓縮檔，將封面圖片和歌詞嵌入到 FLAC 音樂檔案中。

## 功能特色

- 🎵 自動解壓 ZIP 檔案並提取 FLAC 音樂檔案
- 🖼️ 將 JPG/JPEG 封面圖片嵌入到 FLAC 檔案中
- 📝 將 LRC 歌詞檔案嵌入到 FLAC 的元數據中
- 🗂️ 自動整理處理後的檔案到專用資料夾
- ✅ 檢查必要工具的安裝狀態

## 系統需求

- Linux/Unix 系統
- FFmpeg (用於音樂檔案處理)
- unzip (用於解壓檔案)

### 安裝必要工具

**Ubuntu/Debian:**
```bash
sudo apt update
sudo apt install ffmpeg unzip
```

**CentOS/RHEL:**
```bash
sudo yum install ffmpeg unzip
# 或
sudo dnf install ffmpeg unzip
```

## 使用方法

### 1. 準備檔案
將所有要處理的 ZIP 檔案放在腳本所在的目錄中。

### 2. 運行腳本
```bash
# 給腳本執行權限
chmod +x process_music_zips.sh

# 執行腳本
./process_music_zips.sh
```

### 3. 檢查結果
腳本執行完成後會在以下位置找到處理後的檔案：
- `music/` - 包含所有處理好的 FLAC 音樂檔案
- `processed_zips/` - 包含已處理的原始 ZIP 檔案

## 支援的檔案格式

### ZIP 檔案結構
每個 ZIP 檔案應包含：
```
歌曲名稱.zip
├── 歌曲資料夾/
    ├── 歌曲名稱.flac  (必須)
    ├── 歌曲名稱.jpg   (可選 - 封面圖片)
    └── 歌曲名稱.lrc   (可選 - 歌詞檔案)
```

### 支援的檔案類型
- **音樂檔案**: `.flac`
- **封面圖片**: `.jpg`, `.jpeg`
- **歌詞檔案**: `.lrc`

## 處理過程

1. **檢查依賴**: 驗證 FFmpeg 和 unzip 是否已安裝
2. **解壓檔案**: 將 ZIP 檔案解壓到臨時目錄
3. **檔案識別**: 自動識別 FLAC、JPG 和 LRC 檔案
4. **嵌入處理**:
   - 將封面圖片作為 attached_pic 嵌入到 FLAC
   - 將 LRC 歌詞作為 LYRICS 元數據嵌入到 FLAC
5. **檔案整理**: 
   - 處理好的 FLAC 檔案移動到 `music/` 資料夾
   - 原始 ZIP 檔案移動到 `processed_zips/` 資料夾
6. **清理**: 刪除臨時檔案

## 輸出示例

```
開始處理音樂壓縮檔...
==============================
處理: Dragon Smasher.zip
  將嵌入封面圖片
  將嵌入 LRC 歌詞到元數據
  完成: Dragon Smasher.flac
  檔案已移動到 music/ 資料夾
  ZIP 已移動到 processed_zips/ 資料夾

==============================
處理完成！
成功處理: 1 個檔案
處理失敗: 0 個檔案

產出的檔案：
music/ 資料夾中的 FLAC 檔案：
-rw-rw-r-- 1 user user 28127336 Aug  6 17:08 Dragon Smasher.flac
```

## 驗證嵌入的內容

### 檢查封面圖片
```bash
ffprobe -v quiet -select_streams v:0 -show_entries stream=codec_name music/歌曲名稱.flac
```

### 檢查歌詞元數據
```bash
ffprobe -v quiet -show_format music/歌曲名稱.flac | grep LYRICS
```

## 錯誤處理

腳本包含以下錯誤處理機制：
- 檢查必要工具是否安裝
- 驗證 ZIP 檔案是否可以正常解壓
- 確認 FLAC 檔案是否存在
- 如果 FFmpeg 處理失敗，會回退到直接複製原始檔案

## 注意事項

1. **備份重要檔案**: 雖然腳本會保留原始 ZIP 檔案，但建議處理重要檔案前先備份
2. **磁碟空間**: 確保有足夠的磁碟空間存放處理後的檔案
3. **檔案權限**: 確保腳本有讀寫當前目錄的權限
4. **檔案名稱**: 避免使用特殊字符的檔案名稱，可能導致處理失敗

## 疑難排解

### 常見問題

**Q: 提示缺少 FFmpeg 或 unzip**
A: 請按照「系統需求」章節安裝必要工具

**Q: 處理失敗，顯示「無法解壓」**
A: 檢查 ZIP 檔案是否損壞或受密碼保護

**Q: 沒有找到 FLAC 檔案**
A: 確認 ZIP 內部結構符合支援格式

**Q: 封面圖片或歌詞沒有嵌入成功**
A: 檢查 FFmpeg 版本，某些舊版本可能不支援某些功能

### 獲取詳細錯誤資訊

如果需要查看詳細的錯誤資訊，可以修改腳本中的 `&>/dev/null` 為 `2>&1` 來顯示 FFmpeg 的錯誤輸出。

## 版本歷史

- **v1.1**: 添加檔案整理功能，處理後的檔案自動分類存放
- **v1.0**: 基本的 ZIP 處理功能，支援封面和歌詞嵌入

## 授權

此腳本為開源軟體，可自由使用和修改。
