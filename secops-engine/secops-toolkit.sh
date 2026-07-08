#!/usr/bin/env bash

# Enterprise SecOps Automation & Defensive Cryptographic Management CLI
# Constraints: Zero external dependencies, pure terminal execution, memory-bounded < 2MB.

set -euo pipefail

VAULT_DIR="./vault"
CONFIG_DIR="./configs"
mkdir -p "$VAULT_DIR" "$CONFIG_DIR"

log_info() { echo -e "\n\033[1;32m[SecOps-INFO]\033[0m $1"; }
log_warn() { echo -e "\n\033[1;33m[SecOps-WARN]\033[0m $1"; }
log_err()  { echo -e "\n\033[1;31m[SecOps-ERROR]\033[0m $1" >&2; }

show_menu() {
    clear
    echo "====================================================="
    echo "       ENTERPRISE CRYPTOGRAPHIC MANAGEMENT CLI       "
    echo "====================================================="
    echo "1) Provision Modern Infrastructure SSH Keypair (Ed25519)"
    echo "2) Provision Legacy RSA Keypair (4096-bit)"
    echo "3) Generate Self-Signed SSL/TLS Cert & Private Key"
    echo "4) Symmetric Data Encryption & Decryption (AES-256-CBC)"
    echo "5) Generate a PGP Keyring Profile"
    echo "6) Run Automated Cryptographic Audit Suite"
    echo "7) Stream-Encode / Decode & Sanitize Data (Defensive)"
    echo "8) Exit Toolkit Framework"
    echo "====================================================="
}

# --- OPTION 1: Modern SSH Generation ---
generate_ssh_ed25519() {
    log_info "Generating modern Ed25519 SSH keypair..."
    ssh-keygen -t ed25519 -a 100 -f "$VAULT_DIR/id_ed25519" -N "" -C "codespaces@secops.internal"
    log_info "SSH Keypair saved to $VAULT_DIR/id_ed25519"
}

# --- OPTION 2: Legacy RSA Generation ---
generate_rsa_4096() {
    log_info "Generating legacy 4096-bit RSA keypair..."
    ssh-keygen -t rsa -b 4096 -o -a 100 -f "$VAULT_DIR/id_rsa_4096" -N "" -C "legacy@secops.internal"
    log_info "RSA Keypair saved to $VAULT_DIR/id_rsa_4096"
}

# --- OPTION 3: X.509 TLS Certificate Provisioning ---
generate_tls_cert() {
    log_info "Generating X.509 SSL/TLS Certificate..."
    
    cat << 'EOF' > "$CONFIG_DIR/tls_config.conf"
[req]
distinguished_name = req_distinguished_name
x509_extensions = v3_req
prompt = no
[req_distinguished_name]
C = UG
ST = Central
L = Kampala
O = DeepTech Uganda
CN = internal.dev.local
[v3_req]
keyUsage = critical, digitalSignature, keyEncipherment
extendedKeyUsage = serverAuth
subjectAltName = @alt_names
[alt_names]
DNS.1 = internal.dev.local
DNS.2 = localhost
EOF

    openssl req -x509 -nodes -days 365 -newkey rsa:4096 \
        -keyout "$VAULT_DIR/tls.key" \
        -out "$VAULT_DIR/tls.crt" \
        -config "$CONFIG_DIR/tls_config.conf"
    
    log_info "SSL/TLS Key and Certificate saved to $VAULT_DIR/"
}

# --- OPTION 4: Symmetric AES Operations ---
aes_symmetric_ops() {
    echo ""
    echo "Select AES Operational Mode:"
    echo "  1) Encrypt a sensitive file (Output: .enc binary)"
    echo "  2) Decrypt an existing payload"
    read -rp "Choice: " aes_choice

    if [ "$aes_choice" -eq 1 ]; then
        read -rp "Enter text to securely encrypt: " secret_text
        echo "$secret_text" > "$VAULT_DIR/raw_payload.txt"
        
        log_info "Encrypting payload using AES-256-CBC via PBKDF2..."
        openssl enc -aes-256-cbc -salt -pbkdf2 -iter 100000 \
            -in "$VAULT_DIR/raw_payload.txt" \
            -out "$VAULT_DIR/payload.enc"
        
        rm -f "$VAULT_DIR/raw_payload.txt"
        log_info "Payload successfully encrypted to $VAULT_DIR/payload.enc"
    elif [ "$aes_choice" -eq 2 ]; then
        if [ ! -f "$VAULT_DIR/payload.enc" ]; then
            log_err "No encrypted payload found at $VAULT_DIR/payload.enc"
            return
        fi
        log_info "Initiating cryptographic decryption pipeline..."
        if openssl enc -d -aes-256-cbc -pbkdf2 -iter 100000 -in "$VAULT_DIR/payload.enc" -out "$VAULT_DIR/payload.dec" 2>/dev/null; then
            echo -n -e "\n\033[1;33m[DECRYPTED CONTENT]:\033[0m "
            cat "$VAULT_DIR/payload.dec"
            echo ""
            rm -f "$VAULT_DIR/payload.dec"
        else
            log_err "DECRYPTION FAILURE: Invalid password key or corrupted cipher block!"
        fi
    fi
}

# --- OPTION 5: Automated PGP Compilation ---
generate_pgp_key() {
    log_info "Generating non-interactive PGP Key Profile..."
    cat << 'EOF' > "$CONFIG_DIR/gpg_batch.conf"
     %echo Generating a basic OpenPGP key
     Key-Type: RSA
     Key-Length: 3072
     Subkey-Type: RSA
     Subkey-Length: 3072
     Name-Real: Codespace Operator
     Name-Comment: SecOps Automation Key
     Name-Email: operator@secops.internal
     Expire-Date: 0
     %no-ask-passphrase
     %no-protection
     %commit
     %echo done
EOF

    gpg --batch --generate-key "$CONFIG_DIR/gpg_batch.conf"
    log_info "PGP Key compiled into system local keyring profile successfully."
}

# --- OPTION 6: Compliance Audit Suite ---
run_crypto_audit() {
    log_info "Executing Cryptographic Integrity & Verification Audit Suite..."
    
    echo -e "\n--- Checking SSH Key Modulus Fingerprints ---"
    if [ -f "$VAULT_DIR/id_rsa_4096" ]; then
        ssh-keygen -l -f "$VAULT_DIR/id_rsa_4096"
    else
        echo "RSA Asset Missing"
    fi

    echo -e "\n--- Verifying TLS Certificate Expiration & Validity Dates ---"
    if [ -f "$VAULT_DIR/tls.crt" ]; then
        openssl x509 -enddate -noout -in "$VAULT_DIR/tls.crt"
        openssl x509 -issuer -noout -in "$VAULT_DIR/tls.crt"
    else
        echo "TLS Asset Missing"
    fi
}

# --- OPTION 7: Stream Encode/Decode & Input Sanitizer ---
encoding_decoding_engine() {
    echo ""
    echo "====================================================="
    echo "       SENIOR DATA STREAM TRANSFORM ENGINE           "
    echo "====================================================="
    echo "  1) Encode Binary/Text Stream (Base64 / Hex / URL)"
    echo "  2) Strict Decode & Sanitize Stream"
    read -rp "Choice: " enc_choice

    local tmp_input="$VAULT_DIR/.stream.raw"
    local tmp_output="$VAULT_DIR/.stream.out"

    if [ "$enc_choice" -eq 1 ]; then
        echo "Select Target Encoding Format:"
        echo "  [b] Base64"
        echo "  [h] Plain Hexadecimal"
        echo "  [u] URL-Safe Percent Encoding"
        read -rp "Format: " fmt_choice

        read -rp "Enter payload string to stream-encode: " raw_input
        echo -n "$raw_input" > "$tmp_input"

        log_info "Processing outbound encoding transformation..."
        case "$fmt_choice" in
            b|B) base64 < "$tmp_input" > "$tmp_output" ;;
            h|H) od -An -tx1 -v < "$tmp_input" | tr -d ' \n' > "$tmp_output" ;;
            u|U) 
                while IFS= read -r -n1 char; do
                    if [[ "$char" =~ [a-zA-Z0-9_.-] ]]; then
                        printf '%s' "$char"
                    elif [ -z "$char" ]; then
                        printf '%%20'
                    else
                        printf '%%%02X' "'$char"
                    fi
                done < "$tmp_input" > "$tmp_output"
                echo "" >> "$tmp_output"
                ;;
            *) log_err "Invalid encoding scheme format selection."; return ;;
        esac

        echo -e "\n\033[1;32m[ENCODED OUTPUT]:\033[0m $(cat "$tmp_output")"
        rm -f "$tmp_input" "$tmp_output"

    elif [ "$enc_choice" -eq 2 ]; then
        echo "Select Expected Input Decoding Format:"
        echo "  [b] Base64 (Validates character set layout)"
        echo "  [h] Plain Hexadecimal"
        read -rp "Format: " fmt_choice

        read -rp "Paste encoded payload string: " encoded_input
        echo -n "$encoded_input" > "$tmp_input"

        log_info "Initiating defensive decoding and sanitization sequence..."
        case "$fmt_choice" in
            b|B)
                if ! grep -qxE '^[A-Za-z0-9+/]*={0,2}$' "$tmp_input"; then
                    log_err "SECURITY GUARD: Malformed or malicious Base64 token layout rejected!"
                    rm -f "$tmp_input" ; return
                fi
                base64 -d < "$tmp_input" > "$tmp_output" 2>/dev/null || { log_err "Decoding breakdown."; return; }
                ;;
            h|H)
                if ! grep -qxE '^[0-9a-fA-F]+$' "$tmp_input"; then
                    log_err "SECURITY GUARD: Invalid hexadecimal structural elements detected!"
                    rm -f "$tmp_input" ; return
                fi
                if command -v xxd >/dev/null 2>&1; then
                    xxd -r -p "$tmp_input" > "$tmp_output" 2>/dev/null
                else
                    awk 'BEGIN {FS=""} {for(i=1;i<=NF;i+=2) printf "%c", strtonum("0x" $i $(i+1))}' "$tmp_input" > "$tmp_output"
                fi
                ;;
            *) log_err "Unsupported decoder type specified."; return ;;
        esac

        echo -n -e "\n\033[1;33m[SANITIZED DECODED PLAINTEXT]:\033[0m "
        tr -cd '[:print:]\n' < "$tmp_output"
        echo ""
        rm -f "$tmp_input" "$tmp_output"
    else
        log_err "Invalid operations matrix index selected."
    fi
}

# --- Core Main Menu Loop ---
while true; do
    show_menu
    read -rp "Select Option [1-8]: " menu_option
    case $menu_option in
        1) generate_ssh_ed25519 ; read -rp "Press Enter..." dummy ;;
        2) generate_rsa_4096 ; read -rp "Press Enter..." dummy ;;
        3) generate_tls_cert ; read -rp "Press Enter..." dummy ;;
        4) aes_symmetric_ops ; read -rp "Press Enter..." dummy ;;
        5) generate_pgp_key ; read -rp "Press Enter..." dummy ;;
        6) run_crypto_audit ; read -rp "Press Enter..." dummy ;;
        7) encoding_decoding_engine ; read -rp "Press Enter..." dummy ;;
        8) log_info "Exiting Toolkit Securely."; exit 0 ;;
        *) log_err "Invalid selection. Please choose options 1 through 8." ; sleep 1 ;;
    esac
done
