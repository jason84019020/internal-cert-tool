# internal-cert-tool

本工具透過 Docker 環境下的 OpenSSL，自動生成符合現代瀏覽器規範（SAN 擴展、SHA256）的內網自簽憑證。產出的檔案採通用 `.pem` 格式，可直接部署於 **Nginx**、**Vaultwarden** 或 **Docker GUI (noVNC)** 等服務。

## 📋 檔案用途與配置建議

執行後產出的 `certs/` 目錄包含以下關鍵檔案，請依您的服務需求選用：

| 檔案名稱            | 建議配置項 (Nginx / Env) | 說明                                                               |
| :------------------ | :----------------------- | :----------------------------------------------------------------- |
| **`root-ca.crt`**   | (客戶端安裝)             | **根憑證**：需手動匯入至裝置以建立信任。                           |
| **`fullchain.pem`** | `ssl_certificate`        | **完整憑證鏈**：包含 Server 憑證與 Root CA，適用於 Nginx。         |
| **`privkey.pem`**   | `ssl_certificate_key`    | **伺服器私鑰**：僅擁有者可讀寫 (600)。                             |
| **`bundle.pem`**    | (全合一掛載)             | **密鑰憑證包**：包含 Key + Cert + Root，適用於單一檔案驗證的容器。 |

---

## 🚀 使用方式

### 1. 修改設定檔

根據您的需求修改以下兩個 `.conf` 檔案中的 **CN**、**DNS** 與 **IP**：

- **`openssl-root.conf`**:
  ```ini
  [ dn ]
  CN = Private-CA  # <--- 修改您的根憑證名稱 (Common Name)
  ```
- **`openssl-server.conf`**:

  ```ini
  [ dn ]
  CN = Private-Server  # <--- 修改您的伺服器名稱 (Common Name)

  [ alt_names ]
  DNS.1 = localhost    # <--- 修改您的網域
  IP.1  = 127.0.0.1
  IP.2  = 192.168.x.x  # <--- 修改為您的伺服器 IP
  ```

### 2. Docker Compose 配置與執行

請將以下內容加入您的 `docker-compose.yml`：

```yaml
services:
  openssl:
    image: alpine/openssl:latest
    working_dir: /app
    volumes:
      - ./certs:/app/certs
      - ./openssl-root.conf:/app/openssl-root.conf:ro
      - ./openssl-server.conf:/app/openssl-server.conf:ro
      - ./generate-certs.sh:/app/generate-certs.sh
    entrypoint: ""
    command: ["/bin/sh", "/app/generate-certs.sh"]
```

### 3. 執行生成指令

請開啟終端機執行，完成後會自動銷毀容器：

```shell
docker compose run --rm openssl
```

---

## ⚠️ 檔案權限說明 (重要)

由於 Docker 預設以 root 身分執行，產出的檔案（如 privkey.pem）擁有者可能會變更為 root。

若您在 Nginx 或其他服務中遇到 "Permission denied" 錯誤，或在主機上無法編輯檔案，請在產出後執行以下指令將擁有者改回當前使用者：

```Bash
# 將 certs 目錄下的檔案擁有者改為目前登入的使用者
sudo chown -R $USER:$USER ./certs
```

---

## 💻 Windows 客戶端安裝步驟

為了消除瀏覽器 HTTPS 警告並解鎖 Vaultwarden 加密功能 或 noVNC 剪貼簿同步：

1. 開啟憑證：連按兩下 certs/root-ca.crt。

2. 開始安裝：點擊 安裝憑證 -> 選擇 本機電腦。

3. 關鍵儲存層：手動選擇 「將所有憑證放入以下的儲存層」。

4. 選取位置：瀏覽並選取 「受信任的根憑證授權單位」。

5. 完成：重啟瀏覽器（Chrome/Edge）即可看到綠色安全鎖頭。
