# Stage 1: Build environment for sageattention 2
FROM nvidia/cuda:12.9.1-cudnn-devel-ubuntu24.04 AS builder
ENV DEBIAN_FRONTEND=noninteractive

## Add deadsnakes PPA for Python 3.12
RUN apt-get update && \
    apt-get install -y --no-install-recommends software-properties-common gnupg tzdata && \
    add-apt-repository ppa:deadsnakes/ppa && \
    apt-get update

# Install build-time dependencies
RUN apt-get install -y --no-install-recommends \
    python3.12 \
    python3.12-venv \
    python3.12-dev

# Create and activate virtual environment
RUN python3.12 -m venv /workspace/.venv
ENV PATH="/workspace/.venv/bin:$PATH"

# Install PyTorch, build tools, and other dependencies
RUN pip install torch torchvision
RUN pip install "huggingface_hub[cli]" hf-transfer

# 8.0: Ampere (A100)
# 8.6: Ampere (RTX 30XX)
# 8.9: Ada (L40, L40S, RTX 40XX)
# 12.0: Blackwell (RTX 50XX)
ENV TORCH_CUDA_ARCH_LIST="8.0;8.6;8.9;12.0"
RUN pip install sageattention==2.2.0 --no-build-isolation

# Stage 2: Final runtime environment
FROM nvidia/cuda:12.9.1-cudnn-runtime-ubuntu24.04
ENV DEBIAN_FRONTEND=noninteractive
ENV HF_HUB_ENABLE_HF_TRANSFER=1

# Install runtime dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    python3.12 \
    openssh-server \
    git
    
# Set up ssh access
RUN mkdir -p ~/.ssh

# Copy virtual environment from the builder stage
COPY --from=builder /workspace/.venv /workspace/.venv

# Set PATH to use the virtual environment
ENV PATH="/workspace/.venv/bin:$PATH"

WORKDIR /workspace

# Install ComfyUI
COPY scripts/install_comfyui.sh /workspace/setup/install_comfyui.sh
RUN chmod +x /workspace/setup/install_comfyui.sh && \
    /workspace/setup/install_comfyui.sh

# Install custom nodes
COPY scripts/install_custom_nodes.sh /workspace/setup/install_custom_nodes.sh
RUN chmod +x /workspace/setup/install_custom_nodes.sh && \
    /workspace/setup/install_custom_nodes.sh

# Copy startup script
COPY scripts/start.sh /workspace/start.sh

# Purge pip cache before shipping
RUN pip cache purge

EXPOSE 3000
CMD ["/bin/bash", "/workspace/start.sh"]
