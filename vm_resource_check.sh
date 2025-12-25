#!/bin/bash

echo "=== KVM Capacity Check (Load Average Based) ==="

# --- 1. ユーザー入力 ---
read -p "作成したい仮想マシンの vCPU 数: " REQ_CPU
read -p "作成したい仮想マシンの メモリ(MB): " REQ_MEM

# --- 2. 素材集め ---

# 物理CPUの総数 (椅子)
PHY_CPU=$(virsh nodeinfo | grep "CPU(s):" | awk '{print $2}')

# 現在の負荷 (座っている人) - Load Average 15分
CURRENT_LOAD=$(cat /proc/loadavg | awk '{print $3}')

# 利用可能なメモリ (MB) - freeコマンドの "available" 列($7)を使用
HOST_AVAIL_MEM=$(free -m | grep Mem | awk '{print $7}')

# --- 3. 計算（awkで小数計算を行う） ---
MAX_VM_CPU=$(awk -v phy="$PHY_CPU" -v cpu_load="$CURRENT_LOAD" -v req="$REQ_CPU" 'BEGIN {
    empty_slots = phy - cpu_load;
    if (empty_slots < 0) empty_slots = 0;
    print int(empty_slots / req);
}')
# CPU計算ロジック:
# (物理CPU - 現在の負荷) ÷ 新規VMのvCPU
# int() は小数点以下切り捨て

# メモリ計算ロジック:
# 利用可能メモリ ÷ 新規VMのメモリ
MAX_VM_MEM=$((HOST_AVAIL_MEM / REQ_MEM))


# --- 4. 結果表示 ---
echo "-----------------------------------"
echo "[Host Status]"
echo "  Physical CPUs  : $PHY_CPU"
echo "  Current Load   : $CURRENT_LOAD (使用中のCPU数)"
echo "  Avail Memory   : ${HOST_AVAIL_MEM} MB"
echo "-----------------------------------"
echo "[Calculation]"
echo "  CPU的な空き    : $(awk "BEGIN {print $PHY_CPU - $CURRENT_LOAD}") コア分"
echo "  --> $MAX_VM_CPU 台 作成可能"
echo ""
echo "  メモリ的な空き : ${HOST_AVAIL_MEM} MB"
echo "  --> $MAX_VM_MEM 台 作成可能"
echo "-----------------------------------"

# 最終判定
if [ $MAX_VM_CPU -lt $MAX_VM_MEM ]; then
    echo "【結論】 ボトルネックは CPU です。"
    echo "あと 最大 $MAX_VM_CPU 台 作成できます。"
else
    echo "【結論】 ボトルネックは メモリ です。"
    echo "あと 最大 $MAX_VM_MEM 台 作成できます。"
fi

