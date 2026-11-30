#!/bin/bash

source "$(dirname "$(readlink -f "$0")")/library:log.sh"

# Liste des services à désactiver (différence entre les deux listes)
SERVICES_TO_DISABLE=(
    "avahi-daemon.service"
    "bluetooth.service"
    "console-setup.service"
    "cups-browsed.service"
    "cups.service"
    "ModemManager.service"
    "switcheroo-control.service"
    "udisks2.service"
)

# Fonction pour désactiver un service
disable_service() {
    local service=$1
    if systemctl is-active --quiet "$service"; then
        print_message info "Arrêt et désactivation de $service"
        sudo systemctl stop "$service"
        sudo systemctl disable "$service"
        sudo systemctl mask "$service"  # Empêche toute réactivation accidentelle
    else
        print_message warning "$service n'est pas actif, désactivation seule"
        sudo systemctl disable "$service"
        sudo systemctl mask "$service"
    fi
}

# Désactiver chaque service
for service in "${SERVICES_TO_DISABLE[@]}"; do
    if systemctl list-unit-files | grep -q "^$service"; then
        disable_service "$service"
    else
        print_message warning "Service $service non trouvé - ignoré"
    fi
done

print_message success "Opération terminée. Services désactivés:"
for service in "${SERVICES_TO_DISABLE[@]}"; do
    status=$(systemctl is-enabled "$service" 2>/dev/null || echo "missing")
    print_message info "$service: $status"
done