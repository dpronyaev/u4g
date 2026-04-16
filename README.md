# u4g - Управление 4G модемом ClockworkPi uConsole Extension

Скрипт для управления 4G модемом и GPS модулем.

## Использование

### Команды

| Команда | Описание | Требуется sudo |
|---------|----------|----------------|
| `enable` | Включить модем, дождаться подключения, активировать интернет | Да |
| `disable` | Выключить модем и отключить соединение | Да |
| `status` | Показать статус модема (mmcli -L) | Нет |
| `gps` | Получить координаты GPS через AT-команду | Да |

### Примеры

```bash
# Включить модем и подключиться к интернету
sudo u4g enable

# Выключить модем
sudo u4g disable

# Показать статус
u4g status

# Получить GPS координаты
sudo u4g gps

# Справка
u4g --help
```

## Установка в PATH

### Вариант 1: Копирование в /usr/local/bin (рекомендуется)

```bash
sudo cp /home/pdv/dev/4gmanager/u4g.sh /usr/local/bin/u4g
sudo chmod +x /usr/local/bin/u4g
```

### Вариант 2: Символическая ссылка

```bash
sudo ln -s /home/pdv/dev/4gmanager/u4g.sh /usr/local/bin/u4g
```

### Вариант 3: Добавить текущую директорию в PATH

Добавьте в `~/.bashrc` или `~/.zshrc`:

```bash
export PATH="/home/pdv/dev/4gmanager:$PATH"
source ~/.bashrc  # или source ~/.zshrc
```

## Запуск по имени

После установки скрипт доступен как простая команда:

```bash
# Из любой директории
cd /tmp
sudo u4g enable

cd ~
u4g status

cd /var/log
sudo u4g gps
```

Проверка доступности:

```bash
which u4g      # покажет путь к скрипту
u4g --help     # выведет справку
```

## Настройка

Переменные окружения для настройки поведения:

- `MODEM_WAIT_TIMEOUT` - время ожидания модема в секундах (по умолчанию: 120)
- `MMCLI_POLL_INTERVAL` - интервал опроса mmcli в секундах (по умолчанию: 3)

Пример:

```bash
export MODEM_WAIT_TIMEOUT=180
sudo u4g enable
```

## Зависимости

- `mmcli` (ModemManager)
- `socat`
- Права root для команд `enable`, `disable`, `gps`
