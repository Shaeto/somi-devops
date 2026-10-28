#!/usr/bin/sh

# инициализация демонстрационной среды СОМИ

# серийный номер устройства
/usr/bin/echo "00000001" > /var/lib/somi/serial
/usr/bin/chown somi:somi /var/lib/somi/serial
/usr/bin/echo "name=demo box" > /var/lib/somi/registration
/usr/bin/chown somi:somi /var/lib/somi/registration

# обычно на демстрационной машине не используют строгих политик для паролей, отключаем
/usr/bin/somi-cli "/auth/password/policy set value=any"

# удаляем пользователя admin и группу Administators если они были
/usr/bin/somi-cli "/identity/user remove name='admin'"
/usr/bin/somi-cli "/identity/group remove name='Administators'"

# добавляем демонстрационного администратора и выключаем у него флаг необходимости смены пароля при первом заходе
/usr/bin/somi-cli "/identity/user add name='admin' enabled=yes fullname='Administator' email='info@novoscript.ru' req-change-password=no password=demo"

# добавляем группу для демонстрационных администраторов
/usr/bin/somi-cli "/identity/group add name='Administrators' enabled=yes members=( 'admin' ) roles=('somi.write')"

# хранилище для данных
/usr/bin/somi-cli "/storage add name=default type=standard enabled=yes quota-size=1G"

# чтобы не пугать внешнюю инфраструктуру
exit 0
