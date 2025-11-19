#!/bin/bash

set -e

echo "Atualizando pacotes do sistema..."
sudo apt update
sudo apt upgrade -y

echo "Instalando dependências necessárias..."
sudo apt install -y apt-transport-https ca-certificates curl software-properties-common gnupg lsb-release

echo "Configurando chave GPG do Docker..."
sudo mkdir -p /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
sudo chmod a+r /etc/apt/keyrings/docker.gpg

echo "Adicionando repositório oficial do Docker..."
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

echo "Atualizando pacotes novamente para incluir repositório Docker..."
sudo apt update

echo "Instalando Docker Engine e containerd..."
sudo apt install -y docker-ce docker-ce-cli containerd.io

echo "Habilitando e iniciando serviço Docker..."
sudo systemctl enable docker
sudo systemctl start docker

echo "Instalando Docker Compose..."
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose
sudo ln -sf /usr/local/bin/docker-compose /usr/bin/docker-compose

echo "Versões instaladas:"
docker --version
docker-compose --version

echo "Instalação concluída com sucesso!"
