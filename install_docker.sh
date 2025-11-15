#!/bin/bash

# Script de instalação automática do Docker
# Suporta: Ubuntu, Debian, CentOS, Fedora, RHEL
# Inclui correção para erro net.ipv4.ip_unprivileged_port_start

set -e

echo "=========================================="
echo "Script de Instalação do Docker"
echo "=========================================="

# Detectar a distribuição Linux
if [ -f /etc/os-release ]; then
    . /etc/os-release
    OS=$ID
    VERSION=$VERSION_ID
else
    echo "Erro: Não foi possível detectar a distribuição Linux"
    exit 1
fi

echo "Distribuição detectada: $OS $VERSION"

# Configurar sysctl para evitar erro de permissão
echo ""
echo "Configurando parâmetros do kernel..."
echo "net.ipv4.ip_unprivileged_port_start=0" | sudo tee -a /etc/sysctl.conf > /dev/null

# Verificar se já existe no arquivo para não duplicar
sudo sed -i '/^net.ipv4.ip_unprivileged_port_start/d' /etc/sysctl.conf
echo "net.ipv4.ip_unprivileged_port_start=0" | sudo tee -a /etc/sysctl.conf > /dev/null

# Aplicar imediatamente
sudo sysctl -w net.ipv4.ip_unprivileged_port_start=0
echo "✓ Parâmetro net.ipv4.ip_unprivileged_port_start configurado"

# Função para instalar no Debian/Ubuntu
install_debian_ubuntu() {
    echo ""
    echo "Atualizando sistema..."
    sudo apt-get update
    
    echo "Instalando dependências..."
    sudo apt-get install -y \
        apt-transport-https \
        ca-certificates \
        curl \
        gnupg \
        software-properties-common \
        lsb-release
    
    echo "Adicionando chave GPG oficial do Docker..."
    sudo install -m 0755 -d /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/$OS/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
    sudo chmod a+r /etc/apt/keyrings/docker.gpg
    
    echo "Adicionando repositório do Docker..."
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/$OS $(lsb_release -cs) stable" | \
        sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
    
    echo "Atualizando índice de pacotes..."
    sudo apt-get update
    
    echo "Instalando Docker Engine..."
    sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
}

# Função para instalar no CentOS/Fedora/RHEL
install_redhat() {
    echo ""
    echo "Instalando dependências..."
    sudo yum install -y yum-utils
    
    echo "Adicionando repositório do Docker..."
    if [ "$OS" = "centos" ] || [ "$OS" = "rhel" ]; then
        sudo yum-config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo
    else
        sudo dnf config-manager --add-repo https://download.docker.com/linux/fedora/docker-ce.repo
    fi
    
    echo "Instalando Docker Engine..."
    if [ "$OS" = "fedora" ]; then
        sudo dnf install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
    else
        sudo yum install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
    fi
}

# Instalar baseado na distribuição
case $OS in
    ubuntu|debian)
        install_debian_ubuntu
        ;;
    centos|rhel)
        install_redhat
        ;;
    fedora)
        install_redhat
        ;;
    *)
        echo "Distribuição não suportada: $OS"
        echo "Tentando usar script oficial do Docker..."
        curl -fsSL https://get.docker.com -o get-docker.sh
        sudo sh get-docker.sh
        rm get-docker.sh
        ;;
esac

# Iniciar e habilitar o Docker
echo ""
echo "Iniciando serviço do Docker..."
sudo systemctl start docker
sudo systemctl enable docker

# Verificar instalação
echo "Verificando instalação..."
sudo docker --version

# Verificar configuração do sysctl
echo ""
echo "Verificando configuração do kernel:"
sysctl net.ipv4.ip_unprivileged_port_start

# Opcional: Adicionar usuário atual ao grupo docker
echo ""
read -p "Deseja adicionar o usuário atual ($USER) ao grupo docker? (s/n): " -n 1 -r
echo
if [[ $REPLY =~ ^[Ss]$ ]]; then
    sudo usermod -aG docker $USER
    echo "✓ Usuário $USER adicionado ao grupo docker"
    echo "IMPORTANTE: Faça logout e login novamente para as mudanças terem efeito"
fi

# Testar Docker
echo ""
echo "Testando Docker com imagem hello-world..."
if sudo docker run hello-world > /dev/null 2>&1; then
    echo "✓ Teste concluído com sucesso!"
else
    echo "⚠ Houve um problema no teste. Verifique os logs acima."
fi

echo ""
echo "=========================================="
echo "Docker instalado com sucesso!"
echo "=========================================="
echo ""
echo "Configurações aplicadas:"
echo "- Docker Engine e Docker Compose instalados"
echo "- Serviço configurado para iniciar no boot"
echo "- net.ipv4.ip_unprivileged_port_start=0 (portas privilegiadas habilitadas)"
echo ""
