cd ~/scripts_shell
cat << 'EOF' > autoteste_web.sh
#!/bin/bash
# AutoTeste_WEB - Versão 3.3 (Revisada)
# Autor: Daniel Henrique Amorim
# Finalidade: Automação da fase de Reconhecimento e testes preliminares em aplicações Web
# Escopo: Coleta de informações (Ping, WHOIS/RDAP, DNS), fuzzing de diretórios (Dirb/Gobuster),
#         scanner web (Nikto), varredura de portas/serviços (Nmap) e banner grabbing (WhatWeb).
# Use apenas em ambientes devidamente autorizados.

# Atualiza repositórios e garante a instalação das ferramentas necessárias
apt update
apt install -y net-tools whois rdap dirb gobuster nikto nmap
clear

# Portas web padrão caso o usuário pressione Enter sem informar valores
DEFAULT_PORTS="80,8080,443"

# Arquivo de log consolidado e limpeza de saídas anteriores
LOG_FILE="01_pentest_log.txt"
> "$LOG_FILE"
> pentest_dirb.txt
> pentest_dirb_ssl.txt
> pentest_gobuster.txt
> pentest_ip_open_ports.txt
> pentest_nikto.txt
> pentest_whatweb.txt
> pentest_nmap_ips_alvo.txt
> pentest_nmap_vuln.gnmap

echo "Script - AutoTeste_WEB, por Daniel Amorim - Versão 3.3" | tee -a "$LOG_FILE"
echo "Digite o host alvo (Exemplo: scanme.nmap.org):" | tee -a "$LOG_FILE"
read -r host_alvo

echo "Digite as portas alvo (padrão: $DEFAULT_PORTS | Exemplo: 80,8080,443):" | tee -a "$LOG_FILE"
read -r PORTS_INPUT

# Se PORTS_INPUT estiver vazio, utiliza DEFAULT_PORTS
PORTS=${PORTS_INPUT:-$DEFAULT_PORTS}

echo "O host alvo selecionado é: $host_alvo" | tee -a "$LOG_FILE"
echo "As portas alvo selecionadas são: $PORTS" | tee -a "$LOG_FILE"
echo "O log está sendo gravado em tempo real no arquivo: $LOG_FILE" | tee -a "$LOG_FILE"

echo "--- Iniciando reconhecimento e testes web em $host_alvo ---" | tee -a "$LOG_FILE"
echo "--- Data/Hora: $(date) ---" | tee -a "$LOG_FILE"

# Fase 1: Verificação de conectividade (Ping / ICMP)
echo ">>" | tee -a "$LOG_FILE"
echo "✅ Fase 1: Verificando conectividade com Ping (ICMP)..." | tee -a "$LOG_FILE"

if ! ping -c 4 "$host_alvo" > /dev/null 2>&1; then
    echo "" | tee -a "$LOG_FILE"
    echo "⚠️  AVISO: O host '$host_alvo' não respondeu ao Ping (ICMP)." | tee -a "$LOG_FILE"
    echo "ℹ️  Muitos servidores e firewalls bloqueiam o protocolo ICMP (Ping) para se ocultar na rede." | tee -a "$LOG_FILE"
    echo "➡️  Não vamos desistir! Insistindo com as demais etapas de reconhecimento..." | tee -a "$LOG_FILE"
else
    echo "" | tee -a "$LOG_FILE"
    echo "✅ Conectividade básica via ICMP OK." | tee -a "$LOG_FILE"
fi

# Fase 2: Registro de Domínio (WHOIS / RDAP)
echo ">>" | tee -a "$LOG_FILE"
echo "✅ Fase 2: Consulta de registro (WHOIS / RDAP)..." | tee -a "$LOG_FILE"
whois "$host_alvo" >> "$LOG_FILE" 2>&1
echo "" | tee -a "$LOG_FILE"

# Fase 3: Resolução DNS (Host)
echo ">>" >> "$LOG_FILE"
echo "✅ Fase 3: Host - Consulta de IPs, Servidores de E-mail e IPv6 via DNS..." >> "$LOG_FILE"
host "$host_alvo" >> "$LOG_FILE" 2>&1
echo ">>" >> "$LOG_FILE"

# Fase 4: Enumeração de Diretórios e Arquivos Web (Dirb)
echo ">>" | tee -a "$LOG_FILE"
echo "✅ Fase 4: Dirb - Enumeração de Diretórios e Páginas Web..." | tee -a "$LOG_FILE"
echo ">> Dirb HTTP..." >> "$LOG_FILE"
dirb "http://$host_alvo" -S -z 100 -o pentest_dirb.txt -t 50 >> "$LOG_FILE" 2>&1
echo ">> Dirb HTTPS..." >> "$LOG_FILE"
dirb "https://$host_alvo" -S -z 100 -o pentest_dirb_ssl.txt -t 50 >> "$LOG_FILE" 2>&1

# Fase 5: Enumeração de Subdomínios DNS (Gobuster)
echo ">>" | tee -a "$LOG_FILE"
echo "✅ Fase 5: Gobuster - Enumeração de Subdomínios DNS..." | tee -a "$LOG_FILE"
gobuster dns --domain "$host_alvo" -w /usr/share/dirb/wordlists/common.txt -t 30 -o pentest_gobuster.txt >> "$LOG_FILE" 2>&1

# Fase 6: Scanner de Vulnerabilidades Web (Nikto)
echo ">>" | tee -a "$LOG_FILE"
echo "✅ Fase 6: Nikto - Varredura de configurações e falhas Web..." | tee -a "$LOG_FILE"
nikto -o pentest_nikto.txt -p "$PORTS" -h "$host_alvo" >> "$LOG_FILE" 2>&1

# Fase 7: Mapeamento de Portas, Serviços e Scripts NSE (Nmap com -Pn caso ICMP esteja bloqueado)
echo ">>" | tee -a "$LOG_FILE"
echo "✅ Fase 7: Nmap - Identificando serviços e vulnerabilidades..." | tee -a "$LOG_FILE"
if [ "$(id -u)" -eq 0 ]; then
    nmap -Pn -sV -O --script vuln -p "$PORTS" "$host_alvo" -oA pentest_nmap_vuln --min-hostgroup 1000 --min-rate 1000 >> "$LOG_FILE" 2>&1
else
    nmap -Pn -sV --script vuln -p "$PORTS" "$host_alvo" -oA pentest_nmap_vuln --min-hostgroup 1000 --min-rate 1000 >> "$LOG_FILE" 2>&1
fi

# Fase 8: Identificação de Tecnologias e Banners Web (WhatWeb)
echo ">>" | tee -a "$LOG_FILE"
echo "✅ Fase 8: WhatWeb - Banner Grabbing e Tecnologias Web..." | tee -a "$LOG_FILE"
whatweb -a 3 "$host_alvo" -v --log-verbose=pentest_whatweb.txt >> "$LOG_FILE" 2>&1

echo "" | tee -a "$LOG_FILE"
echo "✅ Finalizando..." | tee -a "$LOG_FILE"
echo "Fazendo a sanitização dos dados coletados pelo Nmap... Aguarde." | tee -a "$LOG_FILE"

grep "open" pentest_nmap_vuln.gnmap | cut -d " " -f2 > pentest_nmap_ips_alvo.txt
grep "open" pentest_nmap_vuln.gnmap | awk '{ip=$2; ports=""; for (i=5; i<=NF; i++) {if ($i ~ /open/) {split($i, a, "/"); ports=ports a[1]","}} print ip, ports}' | sed 's/,$//' > pentest_ip_open_ports.txt

echo ">> Cheque os arquivos: pentest_ip_open_ports.txt e pentest_nmap_ips_alvo.txt" | tee -a "$LOG_FILE"
echo "--- Data/Hora da finalização: $(date) ---" | tee -a "$LOG_FILE"
echo ">> FINALIZADO - Verifique o arquivo de log: $LOG_FILE"
EOF
chmod +x autoteste_web.sh
