# Контрольная работа № 2. Nextcloud

Terraform создаёт сеть, подсеть, группу безопасности, ВМ в ru-central1-d и A-запись для files.vvot28.itiscl.ru. В моём каталоге публичная зона vvot28.itiscl.ru называется ru-itiscl-vvot28.

Ansible устанавливает Nextcloud 30.0.17 из [официального ZIP](https://download.nextcloud.com/server/releases/nextcloud-30.0.17.zip). На сервере Ubuntu 24.04, Apache 2.4, PHP 8.3 и PostgreSQL 16.

## Подготовка

Нужны Terraform, настроенный yc, Python 3.12, uv, OpenSSH, openssl, dig и curl. В main.tf проверьте каталог, зону DNS, домен, подсеть и путь к публичному ключу. Путь к приватному ключу указан в ansible.cfg.

```bash
uv venv --python 3.12 .venv
uv pip install --python .venv/bin/python ansible==11.13.0
source .venv/bin/activate
export YC_TOKEN="$(yc iam create-token)"
export NC_DB_PASSWORD="$(openssl rand -hex 24)"
export NC_ADMIN_PASSWORD="$(openssl rand -hex 20)"
```

Эта версия Ansible включает community.postgresql и community.general. Обе команды генерации паролей выполните один раз на новую ВМ. Сохраните тот же терминал для повторного запуска. Если IAM-токен истёк, обновите только YC_TOKEN.

## Запуск

```bash
terraform init
terraform validate
terraform plan
terraform apply
bash inventory.sh
ansible-playbook playbook.yml
```

Скрипт записывает IP из terraform output -raw vm_public_ip и домен в inventory.ini. Ansible подключается по SSH как ubuntu.

## Проверка

```bash
IP=$(terraform output -raw vm_public_ip)
dig +short files.vvot28.itiscl.ru
yc dns zone list-records ru-itiscl-vvot28
curl -sSI http://files.vvot28.itiscl.ru/
curl -sSI "http://$IP/"
terraform apply
ansible-playbook playbook.yml
```

IP должен совпасть с ответом DNS. Оба HTTP-запроса должны вернуть 200 или 302. При повторном запуске ожидаются No changes и changed=0, failed=0.

Откройте http://files.vvot28.itiscl.ru/ и войдите как admin с паролем из NC_ADMIN_PASSWORD. Используйте только временные данные, так как по заданию сайт работает по HTTP.

## Удаление

```bash
terraform destroy
unset YC_TOKEN NC_DB_PASSWORD NC_ADMIN_PASSWORD
```
