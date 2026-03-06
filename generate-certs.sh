#!/bin/sh
#
# OpenSSL 內網憑證產生腳本
#
# 功能：
# 1. 生成 Root CA 私鑰與自簽憑證
# 2. 生成 Server 私鑰與 CSR
# 3. 使用 Root CA 簽發 Server 憑證
#
# 使用方式：
#   chmod +x generate-certs.sh
#   ./generate-certs.sh

set -e

# ================================
# 參數定義
# ================================

# 憑證輸出目錄
CERTS_DIR="certs"

# 憑證有效期限（天）
ROOT_CA_DAYS=3650     # Root CA：10 年
SERVER_CERT_DAYS=825  # Server：符合 Android 建議上限

# OpenSSL 設定檔
ROOT_CONF="openssl-root.conf"
SERVER_CONF="openssl-server.conf"

# Root CA 檔案
ROOT_KEY="${CERTS_DIR}/root-ca.key"
ROOT_CRT="${CERTS_DIR}/root-ca.crt"

# Server 檔案
SERVER_KEY="${CERTS_DIR}/server.key"
SERVER_CSR="${CERTS_DIR}/server.csr"
SERVER_CRT="${CERTS_DIR}/server.crt"

# 部署用 PEM 格式 (由上述檔案合併而成)
SERVER_FULLCHAIN="${CERTS_DIR}/fullchain.pem"
SERVER_PRIVKEY="${CERTS_DIR}/privkey.pem"
SERVER_BUNDLE="${CERTS_DIR}/bundle.pem"

# ================================
# 初始化目錄
# ================================

echo "[01/05] 初始化憑證目錄"

mkdir -p "${CERTS_DIR}"

# ================================
# 生成 Root CA
# ================================

if [ -f "${ROOT_KEY}" ] && [ -f "${ROOT_CRT}" ]; then
  echo "[02/05] 偵測到現有的 Root CA，將保留並使用它"
else
  echo "[02/05] 生成 Root CA 私鑰與自簽憑證（${ROOT_CA_DAYS} days)"

  openssl req -x509 -new -nodes \
    -keyout "${ROOT_KEY}" \
    -out "${ROOT_CRT}" \
    -days "${ROOT_CA_DAYS}" \
    -config "${ROOT_CONF}" \
    > /dev/null 2>&1
fi

# ================================
# 生成 Server 私鑰 + CSR
# ================================

echo "[03/05] 生成 Server 私鑰 + CSR"

openssl req -new -nodes \
  -keyout "${SERVER_KEY}" \
  -out "${SERVER_CSR}" \
  -config "${SERVER_CONF}" \
  > /dev/null 2>&1

# ================================
# 簽發 Server 憑證
# ================================

echo "[04/05] 用 Root CA 簽發 Server 憑證 (${SERVER_CERT_DAYS} days)"
openssl x509 -req \
  -in "${SERVER_CSR}" \
  -CA "${ROOT_CRT}" \
  -CAkey "${ROOT_KEY}" \
  -CAcreateserial \
  -out "${SERVER_CRT}" \
  -days "${SERVER_CERT_DAYS}" \
  -sha256 \
  -extfile "${SERVER_CONF}" \
  -extensions v3_req \
  > /dev/null 2>&1

# ================================
# 建立部署用 PEM 檔案
# ================================

echo "[05/05] 建立部署用 PEM 檔案"

cp "${SERVER_KEY}" "${SERVER_PRIVKEY}"
cat "${SERVER_CRT}" "${ROOT_CRT}" > "${SERVER_FULLCHAIN}"
cat "${SERVER_KEY}" "${SERVER_CRT}" "${ROOT_CRT}" > "${SERVER_BUNDLE}"

# ================================
# 更新憑證權限
# ================================

echo "[Chmod] 更新憑證權限"

chmod 600 "${ROOT_KEY}" "${SERVER_KEY}" "${SERVER_PRIVKEY}" "${SERVER_BUNDLE}"
chmod 644 "${ROOT_CRT}" "${SERVER_CRT}" "${SERVER_FULLCHAIN}"


echo "[Finish] ✅ 憑證產生完成"
echo "======================================================================="
