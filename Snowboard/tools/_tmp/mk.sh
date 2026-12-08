# mk.sh "<call>" — склеивает lib + stages + вызов в один скрипт для execute_luau
{ sed '$d' zone1_lib.luau; cat zone1_stages.luau; echo "return $1"; } 
