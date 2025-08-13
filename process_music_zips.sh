#!/bin/bash

# 檢查是否安裝必要工具
check_dependencies() {
    local missing_deps=()
    
    if ! command -v ffmpeg &> /dev/null; then
        missing_deps+=("ffmpeg")
    fi
    
    if ! command -v unzip &> /dev/null; then
        missing_deps+=("unzip")
    fi
    
    if [ ${#missing_deps[@]} -ne 0 ]; then
        echo "錯誤：缺少必要的工具：${missing_deps[*]}"
        echo "請安裝這些工具後再執行腳本"
        exit 1
    fi
}

# 處理單個壓縮檔的函數
process_zip() {
    local zip_file="$1"
    local base_name=$(basename "$zip_file" .zip)
    local temp_dir="temp_$base_name"
    
    echo "處理: $zip_file"
    
    # 創建臨時目錄並解壓
    mkdir -p "$temp_dir"
    if ! unzip -q "$zip_file" -d "$temp_dir"; then
        echo "錯誤：無法解壓 $zip_file"
        rm -rf "$temp_dir"
        return 1
    fi
    
    # 在解壓的資料夾中查找檔案
    local extracted_dir=$(find "$temp_dir" -mindepth 1 -maxdepth 1 -type d | head -1)
    if [ -z "$extracted_dir" ]; then
        echo "錯誤：在 $zip_file 中找不到資料夾"
        rm -rf "$temp_dir"
        return 1
    fi
    
    # 查找 FLAC、MP3、JPG 和 LRC 檔案
    local flac_file=$(find "$extracted_dir" -type f -iname "*.flac" | head -1)
    local mp3_file=$(find "$extracted_dir" -type f -iname "*.mp3" | head -1)
    local jpg_file=$(find "$extracted_dir" -type f \( -iname "*.jpg" -o -iname "*.jpeg" \) | head -1)
    local lrc_file=$(find "$extracted_dir" -type f -iname "*.lrc" | head -1)
    
    if [ -z "$flac_file" ]; then
        # 若沒有 FLAC，嘗試 MP3 模式（複製音訊流並嵌入封面、歌詞）
        if [ -n "$mp3_file" ]; then
            local output_mp3="${base_name}.mp3"
            echo "  偵測到 MP3，依指定方式嵌入封面與歌詞（不重編碼音訊）"

            # 準備歌詞內容（以 | 取代換行，避免參數斷裂）
            local mp3_metadata_args=()
            if [ -n "$lrc_file" ]; then
                local lrc_content
                lrc_content=$(tr '\n' '|' < "$lrc_file" | sed 's/|$//')
                mp3_metadata_args+=("-metadata" "lyrics-eng=$lrc_content")
            fi

            if [ -n "$jpg_file" ]; then
                if ! ffmpeg -hide_banner -loglevel error -y -i "$mp3_file" -i "$jpg_file" \
                    -map 0:a -map 1:v -c:a copy -c:v copy -disposition:v attached_pic \
                    "${mp3_metadata_args[@]}" "$output_mp3" &>/dev/null; then
                    echo "  錯誤：MP3 處理失敗"
                    rm -rf "$temp_dir"; return 1
                fi
            else
                if ! ffmpeg -hide_banner -loglevel error -y -i "$mp3_file" \
                    -map 0:a -c:a copy "${mp3_metadata_args[@]}" "$output_mp3" &>/dev/null; then
                    echo "  錯誤：MP3 處理失敗"
                    rm -rf "$temp_dir"; return 1
                fi
            fi

            if [ -f "$output_mp3" ]; then
                mv "$output_mp3" "music/"
                echo "  檔案已移動到 music/ 資料夾"
            fi
        else
            echo "錯誤：在 $zip_file 中找不到 FLAC 或 MP3 檔案"
            rm -rf "$temp_dir"
            return 1
        fi
    else
        # 以 FLAC 為來源（維持原有流程）
        local output_flac="${base_name}.flac"

        # 準備 FFmpeg 參數
        local ffmpeg_args=("-i" "$flac_file")
        local metadata_args=()

        # 添加封面圖片
        if [ -n "$jpg_file" ]; then
            ffmpeg_args+=("-i" "$jpg_file")
            ffmpeg_args+=("-map" "0:a" "-map" "1" "-c:a" "copy" "-c:v" "copy" "-disposition:v" "attached_pic")
            echo "  將嵌入封面圖片"
        else
            ffmpeg_args+=("-map" "0:a" "-c:a" "copy")
            echo "  沒有找到封面圖片"
        fi

        # 添加 LRC 歌詞作為元數據
        if [ -n "$lrc_file" ]; then
            local lrc_content
            lrc_content=$(tr '\n' '|' < "$lrc_file" | sed 's/|$//')
            metadata_args+=("-metadata" "LYRICS=$lrc_content")
            echo "  將嵌入 LRC 歌詞到元數據"
        fi

        # 執行 FFmpeg 轉換
        if [ ${#metadata_args[@]} -gt 0 ]; then
            # 有元數據要添加
            if ! ffmpeg "${ffmpeg_args[@]}" "${metadata_args[@]}" "$output_flac" -y &>/dev/null; then
                echo "  警告：無法嵌入元數據，使用基本轉換"
                if ! ffmpeg "${ffmpeg_args[@]}" "$output_flac" -y &>/dev/null; then
                    echo "  錯誤：轉換失敗，直接複製原始 FLAC 檔案"
                    cp "$flac_file" "$output_flac"
                fi
            fi
        else
            # 沒有額外元數據
            if ! ffmpeg "${ffmpeg_args[@]}" "$output_flac" -y &>/dev/null; then
                echo "  錯誤：轉換失敗，直接複製原始 FLAC 檔案"
                cp "$flac_file" "$output_flac"
            fi
        fi

        # 移動處理好的 FLAC 檔案到 music 資料夾
        if [ -f "$output_flac" ]; then
            mv "$output_flac" "music/"
            echo "  檔案已移動到 music/ 資料夾"
        fi
    fi
    
    # 移動原始 ZIP 檔案到 processed_zips 資料夾
    if [ -f "$zip_file" ]; then
        mv "$zip_file" "processed_zips/"
        echo "  ZIP 已移動到 processed_zips/ 資料夾"
    fi
    
    # 清理臨時檔案
    rm -rf "$temp_dir"
    
    echo "  完成: $output_flac"
    return 0
}

# 創建必要的資料夾
create_directories() {
    mkdir -p "music"
    mkdir -p "processed_zips"
    echo "已創建 music/ 和 processed_zips/ 資料夾"
}

# 主要執行邏輯
main() {
    check_dependencies
    create_directories
    
    local processed=0
    local failed=0
    
    echo "開始處理音樂壓縮檔..."
    echo "=============================="
    
    # 處理所有 .zip 檔案
    for zip_file in *.zip; do
        if [ ! -f "$zip_file" ]; then
            echo "沒有找到 .zip 檔案"
            break
        fi
        
        if process_zip "$zip_file"; then
            ((processed++))
        else
            ((failed++))
        fi
        echo ""
    done
    
    echo "=============================="
    echo "處理完成！"
    echo "成功處理: $processed 個檔案"
    if [ $failed -gt 0 ]; then
        echo "處理失敗: $failed 個檔案"
    fi
    
    # 顯示結果檔案
    echo ""
    echo "產出的檔案："
    echo "music/ 資料夾中的 FLAC 檔案："
    ls -la music/*.flac 2>/dev/null || echo "沒有 FLAC 檔案"
    echo ""
    echo "processed_zips/ 資料夾中的 ZIP 檔案："
    ls -la processed_zips/*.zip 2>/dev/null || echo "沒有 ZIP 檔案"
}

# 執行主函數
main "$@"
