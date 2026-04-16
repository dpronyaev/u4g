#!/bin/bash
#
# u4g.sh - Скрипт управления 4G модемом (ClockworkPi uConsole 4G Extension)
#

set -e

MODEM_WAIT_TIMEOUT=${MODEM_WAIT_TIMEOUT:-120}
MMCLI_POLL_INTERVAL=3

usage() {
    cat <<EOF
Управление 4G модемом ClockworkPi uConsole Extension

Использование:
    $0 [команда] [опции]

Команды:
    enable          Включить модем и подключить к интернету
    disable         Выключить модем и отключить интернет соединение
    status          Показать статус модема
    gps             Получить координаты GPS

Опции:
    -h, --help      Показать эту справку

Примеры:
    $ sudo $0 enable              # Включить модем и подключиться к интернету
    $ sudo $0 disable             # Выключить модем
    $ $0 status                   # Показать статус
    $ $0 gps                      # Получить GPS координаты
EOF
}

wait_for_modem() {
    local timeout=$1
    local elapsed=0

    echo "Ожидание появления модема в системе..."

    while [ $elapsed -lt $timeout ]; do
        if mmcli -L 2>/dev/null | grep -q "/org/freedesktop/ModemManager1/Modem/[0-9]"; then
            echo "Модем обнаружен!"
            return 0
        fi
        sleep $MMCLI_POLL_INTERVAL
        elapsed=$((elapsed + MMCLI_POLL_INTERVAL))
        echo -n "."
    done

    echo ""
    echo "Время ожидания ($timeout сек) истекло, модем не найден"
    return 1
}

get_active_modem_path() {
    mmcli -L 2>/dev/null | grep "/org/freedesktop/ModemManager1/Modem/[0-9]" | head -1
}

enable_modem() {
    echo "Включение 4G модема..."

    # Запускаем enable с sudo
    if ! sudo uconsole-4g-cm4 enable; then
        echo "Ошибка: команда 'sudo uconsole-4g-cm4 enable' вернула ошибку"
        return 1
    fi

    # Ждем пока модем появится в системе
    wait_for_modem "$MODEM_WAIT_TIMEOUT" || return 1

    # Получаем путь к modem
    local modem_path=$(get_active_modem_path)
    if [ -z "$modem_path" ]; then
        echo "Ошибка: модем не найден после включения"
        return 1
    fi

    echo "Подключение к сети через модем..."

    # Активируем соединение через mmcli (если нужно)
    local modem_index=$(echo $modem_path | grep -o '[0-9]*')
    if [ -n "$modem_index" ]; then
        # Проверяем статус модема
        echo "Статус модема:"
        mmcli -m $modem_index 2>/dev/null || true

        # Пытаемся активировать PDP контекст (если еще не активен)
        if ! mmcli -m $modem_index | grep -q "active"; then
            echo "Активация соединения..."
            # mmcli обычно автоматически подключает modem при enable
            sleep 5
        fi
    fi

    echo ""
    echo "4G модем включен и готов к работе"
}

disable_modem() {
    echo "Выключение 4G модема..."

    # Останавливаем соединение через mmcli (если нужно)
    local modem_path=$(get_active_modem_path)
    if [ -n "$modem_path" ]; then
        local modem_index=$(echo $modem_path | grep -o '[0-9]*')
        if [ -n "$modem_index" ]; then
            echo "Отключение модема..."
            mmcli -m $modem_index 2>/dev/null || true
        fi
    fi

    # Останавливаем modem с sudo
    if ! sudo uconsole-4g-cm4 disable; then
        echo "Ошибка: команда 'sudo uconsole-4g-cm4 disable' вернула ошибку"
        return 1
    fi

    echo "4G модем выключен"
}

show_status() {
    echo "=== Статус 4G модема ==="
    echo ""

    # Проверяем, запущен ли modem
    if sudo uconsole-4g-cm4 enable --dry-run 2>/dev/null || \
       mmcli -L 2>/dev/null | grep -q "/org/freedesktop/ModemManager1/Modem/[0-9]"; then
        echo "Статус: ВКЛЮЧЕН"
    else
        echo "Статус: ВЫКЛЮЧЕН"
    fi

    echo ""
    echo "=== Найденные модемы ==="
    mmcli -L 2>/dev/null || echo "(mmcli не найден или нет прав)"

    if [ -n "$(mmcli -L 2>/dev/null | grep "/org/freedesktop/ModemManager1/Modem/[0-9]")" ]; then
        local modem_path=$(get_active_modem_path)
        local modem_index=$(echo $modem_path | grep -o '[0-9]*')

        echo ""
        echo "=== Детали модема ==="
        mmcli -m $modem_index 2>/dev/null || true
    fi
}

get_gps_coords() {
    echo "Получение GPS координат..."

    # Читаем координаты через ttyUSB3
    local gps_data=$(echo -en "AT+CGPSINFO\r\n" | sudo socat - /dev/ttyUSB3,crnl 2>/dev/null)

    if [ $? -eq 0 ] && [ -n "$gps_data" ]; then
        echo ""
        echo "GPS данные:"
        echo "$gps_data"
    else
        echo "Ошибка: не удалось получить GPS координаты (проверьте /dev/ttyUSB3)"
        return 1
    fi
}

main() {
    local cmd=${1:-help}

    case $cmd in
        enable)
            if [ "$(id -u)" -ne 0 ]; then
                echo "Требуется root для включения модема"
                echo "Запуск с sudo..."
                exec sudo "$0" enable
            fi
            enable_modem
            ;;
        disable)
            if [ "$(id -u)" -ne 0 ]; then
                echo "Требуется root для выключения модема"
                echo "Запуск с sudo..."
                exec sudo "$0" disable
            fi
            disable_modem
            ;;
        status)
            show_status
            ;;
        gps)
            if [ "$(id -u)" -ne 0 ]; then
                echo "Требуется root для получения GPS координат"
                echo "Запуск с sudo..."
                exec sudo "$0" gps
            fi
            get_gps_coords
            ;;
        help|--help|-h)
            usage
            ;;
        *)
            echo "Неизвестная команда: $cmd"
            usage
            exit 1
            ;;
    esac
}

main "$@"
