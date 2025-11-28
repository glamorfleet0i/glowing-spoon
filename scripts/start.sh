#!/bin/bash

echo "[Initializing system...]"

# Generate system host keys if not already present
host_key_files=(
    /etc/ssh/ssh_host_rsa_key
    /etc/ssh/ssh_host_ecdsa_key
    /etc/ssh/ssh_host_ed25519_key
)

for file in "${host_key_files[@]}"; do
    if [[ ! -f "$file" ]]; then
        echo "[Generating SSH Host Keys...]"
        ssh-keygen -A
        if [[ $? -eq 0 ]]; then # Ensure successful key generation
            echo "[SSH Host Keys successfully generated.]"
        else
            echo "[Error generating SSH Host Keys! Exiting...]"
            exit 1
        fi
        break
    fi
done

# Add user SSH public key to authorized_keys if not already present
mkdir -p ~/.ssh
chmod 700 ~/.ssh
if ! grep -qF "$PUBLIC_KEY" ~/.ssh/authorized_keys; then
  echo "$PUBLIC_KEY" >> ~/.ssh/authorized_keys
  chmod 600 ~/.ssh/authorized_keys
  echo "[Added user SSH public key to authorized_keys.]"
fi

# Start sshd
service ssh start

# Read password hash from $COMFY_LOGIN_PASSWORD_HASH if it isn't blank and write to the file "/workspace/ComfyUI/login/PASSWORD"
if [ ! -z "$COMFY_LOGIN_PASSWORD_HASH" ]; then
    mkdir -p /workspace/ComfyUI/login
    echo $COMFY_LOGIN_PASSWORD_HASH > /workspace/ComfyUI/login/PASSWORD
    echo "[PASSWORD hash for ComfyUI-Login found and added.]"
fi

# Start ComfyUI
echo "[Starting ComfyUI...]"
: ${COMFYUI_PORT:=3000}
python /workspace/ComfyUI/main.py --listen=0.0.0.0 --port=$COMFYUI_PORT --use-sage-attention &

echo "[Ready!]"

sleep infinity