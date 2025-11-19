.data
board: .space 225         # 15x15 = 225 bytes
input_str: .space 20      # Chuỗi nhập tối đa 9 ký tự

prompt_p1: .asciiz "Player 1 (X) - Enter coordinates (row col): "
prompt_p2: .asciiz "Player 2 (O) - Enter coordinates (row col): "
newline: .asciiz "\n"
invalid: .asciiz "Invalid input! Coordinates must be 0-14. Please enter again: "
invalid_occupied: .asciiz "Invalid move! Cell already occupied. Please enter"
again: "
invalid_format: .asciiz "Wrong format! Please enter again: "
tie_game: .asciiz "GAME TIE"    
player1_win_msg: .asciiz "PLAYER 1 WON"
player2_win_msg: .asciiz "PLAYER 2 WON"
result_file: .asciiz "result.txt"     
space: .asciiz " "           

.text
main:
    # 1. Initialize board to '.'
    la $t0, board
    li $t1, 225
    li $t2, '.'
init_loop:
    sb $t2, 0($t0)
    addiu $t0, $t0, 1
    addiu $t1, $t1, -1
    bgtz $t1, init_loop

    # 2. Khởi tạo biến đếm
    li $s1, 0       # $s1 = số ô đã điền

    # 3. Print board lần đầu
    jal print_board

game_loop:

    # Player 1 turn
player1_turn:
    li $v0, 4
    la $a0, prompt_p1
    syscall

    j read_and_validate_p1
    
    continue_read_and_validate_p1:
    # $t7 = index
    la $t8, board
    add $t8, $t8, $t7
    li $t9, 'X'
    sb $t9, 0($t8)

    addiu $s1, $s1, 1   # tăng số nước đã đi

    j print_board1

    continue_p1:
    # --------------------------

    move $a0, $t7       # index
    li $a1, 'X'         # player 'X'
    jal check_win       # gọi kiểm tra thắng
    beq $v0, 1, player1_win

    
    # Kiểm tra nếu full board
    li $t0, 225
    beq $s1, $t0, game_tie

    # Player 2 turn
player2_turn:
    li $v0, 4
    la $a0, prompt_p2
    syscall

    jal read_and_validate_p2
    
    continue_read_and_validate_p2:
    # $t7 = index
    la $t8, board
    add $t8, $t8, $t7
    li $t9, 'O'
    sb $t9, 0($t8)

    addiu $s1, $s1, 1   # tăng số nước đã đi

    j print_board2

    continue_p2:
    
    move $a0, $t7       # index
    li $a1, 'O'         # player 'O'
    jal check_win       # gọi kiểm tra thắng
    beq $v0, 1, player2_win
    
    
    # Kiểm tra nếu full board
    li $t0, 225
    beq $s1, $t0, game_tie

    j game_loop

game_tie:

    la $a0, tie_game
    move $t7, $a0
    jal write_result

    li $v0, 4
    la $a0, tie_game
    syscall

    li $v0, 10
    syscall


# --------------------------------------
# read_and_validate player 1
read_and_validate_p1:
    # Nhập input chuỗi
    li $v0, 8
    la $a0, input_str
    li $a1, 10
    syscall

    la $t5, input_str
    
remove_newline:
    lb $t6, 0($t5)
    beqz $t6, done_remove
    beq $t6, 10, replace_zero   # ascii 10 = '\n'
    addi $t5, $t5, 1
    j remove_newline

replace_zero:
    sb $zero, 0($t5)            # thay '\n' thành '\0'
done_remove:

    # Khởi tạo
    la $t0, input_str    # $t0 trỏ vào đầu chuỗi
    la $t2, input_str    # $t2 sẽ trỏ vào từng kí tự
    li $t3, 0            # Biến đếm độ dài số đầu tiên
    li $t4, 0            # <-- NEW: flag_found_space = 0

find_comma:
    lb $t1, 0($t2)
    beqz $t1, check_comma

    li $t7, 44           # ASCII ','
    beq $t1, $t7, split_comma

    # Cho phép số hoặc dấu '-' nếu đúng vị trí
    li $t8, 48
    li $t9, 57
    blt $t1, $t8, check_minus_or_wrong
    bgt $t1, $t9, check_minus_or_wrong

    addiu $t2, $t2, 1
    addiu $t3, $t3, 1
    j find_comma

check_minus_or_wrong:
    li $t7, 45            # ASCII '-'
    beq $t1, $t7, check_minus_position
    j wrong_format

check_minus_position:
    # Dấu '-' chỉ hợp lệ nếu nó là ký tự đầu tiên
    beq $t0, $t2, continue_find_comma  # Nếu là ký tự đầu tiên thì ok
    j wrong_format

continue_find_comma:
    addiu $t2, $t2, 1
    j find_comma

split_comma:
    # Gặp dấu ',' lần đầu tiên
    addiu $t4, $t4, 1
    sb $zero, 0($t2)        # Chia chuỗi bằng '\0'
    addiu $t2, $t2, 1       # Qua phần số thứ 2

    move $s4,$t2
    # Kiểm tra ký tự đầu tiên sau dấu ',' phải là số
    lb $t1, 0($t2)
    li $t8, 48
    li $t9, 57
    blt $t1, $t8, check_minus_or_wrong2
    bgt $t1, $t9, check_minus_or_wrong2

    j after_split
    
check_minus_or_wrong2:
    li $t7, 45            # ASCII '-'
    beq $t1, $t7, continue_after_split
    j wrong_format

continue_after_split:
    addiu $t2, $t2, 1
    j after_split    

check_comma:
    # Nếu đọc hết chuỗi mà chưa gặp ',', lỗi
    li $v0, 4
    la $a0, invalid_format
    syscall
    j read_and_validate_p1

after_split:
    # Check nếu gặp thêm 1 dấu ',' nữa sau split --> Sai format

    lb $t1, 0($t2)
    beqz $t1, parse_numbers
    li $t7, 44
    beq $t1, $t7, wrong_format   # Nếu thấy dấu ',' lần nữa => lỗi
    addiu $t2, $t2, 1
    j after_split
            
parse_numbers:
    # Địa chỉ số 1: input_str
    # Địa chỉ số 2: $t2

    # Chuyển chuỗi số 1 thành số nguyên
    la $a0, input_str
    j atoi_row_p1
    continue_row_p1:
    move $s2, $v0         # Lưu số 1 vào $s2 (row)

    # Chuyển chuỗi số 2 thành số nguyên
    move $a0, $s4
    j atoi_column_p1
    continue_column_p1:
    move $s3, $v0         # Lưu số 2 vào $s3 (column)

    # Check 0 <= a, b <= 14
    bltz $s2, invalid_input
    bltz $s3, invalid_input
    li $t5, 14
    bgt $s2, $t5, invalid_input
    bgt $s3, $t5, invalid_input

    # Tính index
    li $t6, 15
    mul $t7, $s2, $t6
    add $t7, $t7, $s3

    # Kiểm tra nếu ô đó trống '.'
    la $t8, board
    add $t8, $t8, $t7
    lb $t9, 0($t8)
    li $s0, '.'
    bne $t9, $s0, invalid_coordinate

    j continue_read_and_validate_p1

invalid_input:
    li $v0, 4
    la $a0, invalid
    syscall
    j read_and_validate_p1

invalid_coordinate:
    li $v0, 4
    la $a0, invalid_occupied
    syscall
    j read_and_validate_p1      
    
wrong_format:
    # Nếu hết chuỗi mà không gặp khoảng trắng
    li $v0, 4
    la $a0, invalid_format
    syscall
    j read_and_validate_p1

# read and validate player 2
read_and_validate_p2:
    # Nhập input chuỗi
    li $v0, 8
    la $a0, input_str
    li $a1, 10
    syscall

    la $t5, input_str
    
remove_newline2:
    lb $t6, 0($t5)
    beqz $t6, done_remove2
    beq $t6, 10, replace_zero2   # ascii 10 = '\n'
    addi $t5, $t5, 1
    j remove_newline2

replace_zero2:
    sb $zero, 0($t5)            # thay '\n' thành '\0'
done_remove2:

    # Khởi tạo
    la $t0, input_str    # $t0 trỏ vào đầu chuỗi
    la $t2, input_str    # $t2 sẽ trỏ vào từng kí tự
    li $t3, 0            # Biến đếm độ dài số đầu tiên
    li $t4, 0            # <-- NEW: flag_found_space = 0

find_comma2:
    lb $t1, 0($t2)
    beqz $t1, check_comma2

    li $t7, 44           # ASCII ','
    beq $t1, $t7, split_comma2

    # Cho phép số hoặc dấu '-' nếu đúng vị trí
    li $t8, 48
    li $t9, 57
    blt $t1, $t8, check_minus_or_wrong3
    bgt $t1, $t9, check_minus_or_wrong3

    addiu $t2, $t2, 1
    addiu $t3, $t3, 1
    j find_comma2

check_minus_or_wrong3:
    li $t7, 45            # ASCII '-'
    beq $t1, $t7, check_minus_position2
    j wrong_format2

check_minus_position2:
    # Dấu '-' chỉ hợp lệ nếu nó là ký tự đầu tiên
    beq $t0, $t2, continue_find_comma2  # Nếu là ký tự đầu tiên thì ok
    j wrong_format2
    
continue_find_comma2:
    addiu $t2, $t2, 1
    j find_comma2    
       
split_comma2:
    # Gặp dấu ',' lần đầu tiên
    addiu $t4, $t4, 1
    sb $zero, 0($t2)        # Chia chuỗi bằng '\0'
    addiu $t2, $t2, 1       # Qua phần số thứ 2

    move $s4,$t2
    # Kiểm tra ký tự đầu tiên sau dấu ',' phải là số
    lb $t1, 0($t2)
    li $t8, 48
    li $t9, 57
    blt $t1, $t8, check_minus_or_wrong4
    bgt $t1, $t9, check_minus_or_wrong4

    j after_split2
    
check_minus_or_wrong4:
    li $t7, 45            # ASCII '-'
    beq $t1, $t7, continue_after_split2
    j wrong_format2

continue_after_split2:
    addiu $t2, $t2, 1
    j after_split2

check_comma2:
    # Nếu đọc hết chuỗi mà chưa gặp ',', lỗi
    li $v0, 4
    la $a0, invalid_format
    syscall
    j read_and_validate_p2

after_split2:
    # Check nếu gặp thêm 1 dấu ',' nữa sau split --> Sai format

    lb $t1, 0($t2)
    beqz $t1, parse_numbers2
    li $t7, 44
    beq $t1, $t7, wrong_format2   # Nếu thấy dấu ',' lần nữa => lỗi
    addiu $t2, $t2, 1
    j after_split2   
         
parse_numbers2:
    # Địa chỉ số 1: input_str
    # Địa chỉ số 2: $t2

    # Chuyển chuỗi số 1 thành số nguyên
    la $a0, input_str
    j atoi_row_p2
    continue_row_p2:
    move $s2, $v0         # Lưu số 1 vào $s2 (row)

    # Chuyển chuỗi số 2 thành số nguyên
    move $a0, $s4
    j atoi_column_p2
    continue_column_p2:
    move $s3, $v0         # Lưu số 2 vào $s3 (column)

    # Check 0 <= a, b <= 14
    bltz $s2, invalid_input2
    bltz $s3, invalid_input2
    li $t5, 14
    bgt $s2, $t5, invalid_input2
    bgt $s3, $t5, invalid_input2

    # Tính index
    li $t6, 15
    mul $t7, $s2, $t6
    add $t7, $t7, $s3

    # Kiểm tra nếu ô đó trống '.'
    la $t8, board
    add $t8, $t8, $t7
    lb $t9, 0($t8)
    li $s0, '.'
    bne $t9, $s0, invalid_coordinate2

    j continue_read_and_validate_p2

invalid_input2:
    li $v0, 4
    la $a0, invalid
    syscall
    j read_and_validate_p2

invalid_coordinate2:
    li $v0, 4
    la $a0, invalid_occupied
    syscall
    j read_and_validate_p2

wrong_format2:
    # Nếu hết chuỗi mà không gặp khoảng trắng
    li $v0, 4
    la $a0, invalid_format
    syscall
    j read_and_validate_p2

#--------------------------------------------------------------
# split string + convert to number player 1
atoi_row_p1:
    li $v0, 0          # Khởi tạo kết quả = 0
    li $t7, 1          # $t7 = dấu số, mặc định = dương (1)

    lb $t4, 0($a0)     # đọc ký tự đầu tiên
    li $t5, 45         # ASCII của '-'
    bne $t4, $t5, atoi_loop_row_p1  # nếu không phải '-', vào đọc số luôn

    # Nếu là '-', thì đảo dấu
    li $t7, -1
    addi $a0, $a0, 1    # bỏ qua dấu '-' sang chữ số kế tiếp

atoi_loop_row_p1:
    lb $t4, 0($a0)      # đọc 1 ký tự
    beqz $t4, atoi_done_row_p1 # nếu null -> kết thúc
    li $t5, 48          # ký tự '0'
    sub $t4, $t4, $t5   # trừ '0' để ra số
    mul $v0, $v0, 10    # nhân kết quả hiện tại với 10
    add $v0, $v0, $t4   # cộng thêm số mới
    addi $a0, $a0, 1    # sang ký tự tiếp
    j atoi_loop_row_p1

atoi_done_row_p1:
    mul $v0, $v0, $t7   # nếu ban đầu có dấu '-', đảo dấu kết quả
    j continue_row_p1
    
atoi_column_p1:
    li $v0, 0          # Khởi tạo kết quả = 0
    li $t7, 1          # $t7 = dấu số, mặc định = dương (1)

    lb $t4, 0($a0)     # đọc ký tự đầu tiên
    li $t5, 45         # ASCII của '-'
    bne $t4, $t5, atoi_loop_column_p1  # nếu không phải '-', vào đọc số luôn

    # Nếu là '-', thì đảo dấu
    li $t7, -1
    addi $a0, $a0, 1    # bỏ qua dấu '-' sang chữ số kế tiếp

atoi_loop_column_p1:
    lb $t4, 0($a0)      # đọc 1 ký tự
    beqz $t4, atoi_done_column_p1 # nếu null -> kết thúc
    li $t5, 48          # ký tự '0'
    sub $t4, $t4, $t5   # trừ '0' để ra số
    mul $v0, $v0, 10    # nhân kết quả hiện tại với 10
    add $v0, $v0, $t4   # cộng thêm số mới
    addi $a0, $a0, 1    # sang ký tự tiếp
    j atoi_loop_column_p1

atoi_done_column_p1:
    mul $v0, $v0, $t7   # nếu ban đầu có dấu '-', đảo dấu kết quả
    j continue_column_p1
     
# split string + convert to number player 2
atoi_row_p2:
    li $v0, 0          # Khởi tạo kết quả = 0
    li $t7, 1          # $t7 = dấu số, mặc định = dương (1)

    lb $t4, 0($a0)     # đọc ký tự đầu tiên
    li $t5, 45         # ASCII của '-'
    bne $t4, $t5, atoi_loop_row_p2  # nếu không phải '-', vào đọc số luôn

    # Nếu là '-', thì đảo dấu
    li $t7, -1
    addi $a0, $a0, 1    # bỏ qua dấu '-' sang chữ số kế tiếp

atoi_loop_row_p2:
    lb $t4, 0($a0)      # đọc 1 ký tự
    beqz $t4, atoi_done_row_p2 # nếu null -> kết thúc
    li $t5, 48          # ký tự '0'
    sub $t4, $t4, $t5   # trừ '0' để ra số
    mul $v0, $v0, 10    # nhân kết quả hiện tại với 10
    add $v0, $v0, $t4   # cộng thêm số mới
    addi $a0, $a0, 1    # sang ký tự tiếp
    j atoi_loop_row_p2

atoi_done_row_p2:
    mul $v0, $v0, $t7   # nếu ban đầu có dấu '-', đảo dấu kết quả
    j continue_row_p2
    
atoi_column_p2:
    li $v0, 0          # Khởi tạo kết quả = 0
    li $t7, 1          # $t7 = dấu số, mặc định = dương (1)

    lb $t4, 0($a0)     # đọc ký tự đầu tiên
    li $t5, 45         # ASCII của '-'
    bne $t4, $t5, atoi_loop_column_p2  # nếu không phải '-', vào đọc số luôn

    # Nếu là '-', thì đảo dấu
    li $t7, -1
    addi $a0, $a0, 1    # bỏ qua dấu '-' sang chữ số kế tiếp

atoi_loop_column_p2:
    lb $t4, 0($a0)      # đọc 1 ký tự
    beqz $t4, atoi_done_column_p2 # nếu null -> kết thúc
    li $t5, 48          # ký tự '0'
    sub $t4, $t4, $t5   # trừ '0' để ra số
    mul $v0, $v0, 10    # nhân kết quả hiện tại với 10
    add $v0, $v0, $t4   # cộng thêm số mới
    addi $a0, $a0, 1    # sang ký tự tiếp
    j atoi_loop_column_p2

atoi_done_column_p2:
    mul $v0, $v0, $t7   # nếu ban đầu có dấu '-', đảo dấu kết quả
    j continue_column_p2    
 
# -------------------------------------------------------------
# print_board init
print_board:
    la $t0, board
    li $t1, 0
print_loop:
    lb $a0, 0($t0)
    li $v0, 11
    syscall

    # In khoảng trắng sau mỗi ô
    li $v0, 11
    li $a0, 32
    syscall

    addiu $t0, $t0, 1
    addiu $t1, $t1, 1

    li $t2, 15
    rem $t3, $t1, $t2
    bnez $t3, no_newline

    # Xuống dòng sau mỗi 15 ô
    li $v0, 4
    la $a0, newline
    syscall
no_newline:
    li $t4, 225
    blt $t1, $t4, print_loop
    jr $ra

#print board p1
print_board1:
    la $t0, board
    li $t1, 0
print_loop1:
    lb $a0, 0($t0)
    li $v0, 11
    syscall

    # In khoảng trắng sau mỗi ô
    li $v0, 11
    li $a0, 32
    syscall

    addiu $t0, $t0, 1
    addiu $t1, $t1, 1

    li $t2, 15
    rem $t3, $t1, $t2
    bnez $t3, no_newline1

    # Xuống dòng sau mỗi 15 ô
    li $v0, 4
    la $a0, newline
    syscall
no_newline1:
    li $t4, 225
    blt $t1, $t4, print_loop1
    j continue_p1
    
#print board p2
print_board2:
    la $t0, board
    li $t1, 0
print_loop2:
    lb $a0, 0($t0)
    li $v0, 11
    syscall

    # In khoảng trắng sau mỗi ô
    li $v0, 11
    li $a0, 32
    syscall

    addiu $t0, $t0, 1
    addiu $t1, $t1, 1

    li $t2, 15
    rem $t3, $t1, $t2
    bnez $t3, no_newline2

    # Xuống dòng sau mỗi 15 ô
    li $v0, 4
    la $a0, newline
    syscall
no_newline2:
    li $t4, 225
    blt $t1, $t4, print_loop2
    j continue_p2   


player1_win:
    la $a0, player1_win_msg   
    move $t7, $a0             
    jal write_result

    li $v0, 4
    la $a0, player1_win_msg   
    syscall

    li $v0, 10
    syscall


player2_win:
    la $a0, player2_win_msg
    move $t7, $a0
    jal write_result

    li $v0, 4
    la $a0, player2_win_msg   # <- gán lại $a0
    syscall

    li $v0, 10
    syscall


# ----------------------------
# check_win:
# Input:
#   $a0: index nước vừa đánh (row*15 + col)
#   $a1: ký tự người chơi ('X' hoặc 'O')
# Output:
#   $v0 = 1 nếu thắng
#   $v0 = 0 nếu chưa thắng

check_win:
    la $t0, board         # base address của board[]
    move $t9, $a0         # index nước vừa đánh
    li $t6, 5             # số lượng cần để thắng

    # ==== Kiểm tra HƯỚNG NGANG: ← → ====
    li $t5, 1
    li $t3, -1
    move $t2, $t9
check_horizontal_left:
    add $t2, $t2, $t3
    bltz $t2, check_horizontal_right
    li $t4, 225
    bge $t2, $t4, check_horizontal_right
    rem $t7, $t2, 15
    rem $t8, $t9, 15
    bgt $t7, $t8, check_horizontal_right

    add $t1, $t0, $t2
    lb $t1, 0($t1)
    bne $t1, $a1, check_horizontal_right

    addi $t5, $t5, 1
    j check_horizontal_left
check_horizontal_right:
    li $t3, 1
    move $t2, $t9
check_horizontal_right_loop:
    add $t2, $t2, $t3
    bltz $t2, check_horizontal_done
    li $t4, 225
    bge $t2, $t4, check_horizontal_done
    rem $t7, $t2, 15
    rem $t8, $t9, 15
    blt $t7, $t8, check_horizontal_done

    add $t1, $t0, $t2
    lb $t1, 0($t1)
    bne $t1, $a1, check_horizontal_done

    addi $t5, $t5, 1
    j check_horizontal_right_loop
check_horizontal_done:
    bge $t5, $t6, win_found

    # ==== Kiểm tra HƯỚNG DỌC: ↑ ↓ ====
    li $t5, 1
    li $t3, -15
    move $t2, $t9
check_vertical_up:
    add $t2, $t2, $t3
    bltz $t2, check_vertical_down
    li $t4, 225
    bge $t2, $t4, check_vertical_down

    add $t1, $t0, $t2
    lb $t1, 0($t1)
    bne $t1, $a1, check_vertical_down

    addi $t5, $t5, 1
    j check_vertical_up
check_vertical_down:
    li $t3, 15
    move $t2, $t9
check_vertical_down_loop:
    add $t2, $t2, $t3
    bltz $t2, check_vertical_done
    li $t4, 225
    bge $t2, $t4, check_vertical_done

    add $t1, $t0, $t2
    lb $t1, 0($t1)
    bne $t1, $a1, check_vertical_done

    addi $t5, $t5, 1
    j check_vertical_down_loop
check_vertical_done:
    bge $t5, $t6, win_found

    # ==== Kiểm tra CHÉO TRÁI PHẢI: ↗ + ↘ ====
    li $t5, 1
    li $t3, -16           # ↗
    move $t2, $t9
check_diagonal_up_left:
    add $t2, $t2, $t3
    bltz $t2, check_diagonal_down_right_entry
    li $t4, 225
    bge $t2, $t4, check_diagonal_down_right_entry
    rem $t7, $t2, 15
    rem $t8, $t9, 15
    bgt $t7, $t8, check_diagonal_down_right_entry

    add $t1, $t0, $t2
    lb $t1, 0($t1)
    bne $t1, $a1, check_diagonal_down_right_entry

    addi $t5, $t5, 1
    j check_diagonal_up_left

check_diagonal_down_right_entry:
    li $t3, 16            # ↘
check_diagonal_down_right:
    add $t2, $t2, $t3
    bltz $t2, check_diagonal_right_left
    li $t4, 225
    bge $t2, $t4, check_diagonal_right_left
    rem $t7, $t2, 15
    rem $t8, $t9, 15
    blt $t7, $t8, check_diagonal_right_left

    add $t1, $t0, $t2
    lb $t1, 0($t1)
    bne $t1, $a1, check_diagonal_right_left

    addi $t5, $t5, 1
    j check_diagonal_down_right

    # ==== Kiểm tra CHÉO PHẢI TRÁI: ↖ + ↙ ====
check_diagonal_right_left:
    bge $t5, $t6, win_found
    li $t5, 1
    li $t3, -14           # ↖
    move $t2, $t9
check_diagonal_up_right:
    add $t2, $t2, $t3
    bltz $t2, check_diagonal_down_left_entry
    li $t4, 225
    bge $t2, $t4, check_diagonal_down_left_entry
    rem $t7, $t2, 15
    rem $t8, $t9, 15
    blt $t7, $t8, check_diagonal_down_left_entry

    add $t1, $t0, $t2
    lb $t1, 0($t1)
    bne $t1, $a1, check_diagonal_down_left_entry

    addi $t5, $t5, 1
    j check_diagonal_up_right

check_diagonal_down_left_entry:
    li $t3, 14            # ↙
check_diagonal_down_left:
    add $t2, $t2, $t3
    bltz $t2, check_win_end
    li $t4, 225
    bge $t2, $t4, check_win_end
    rem $t7, $t2, 15
    rem $t8, $t9, 15
    bgt $t7, $t8, check_win_end

    add $t1, $t0, $t2
    lb $t1, 0($t1)
    bne $t1, $a1, check_win_end

    addi $t5, $t5, 1
    j check_diagonal_down_left

check_win_end:
    bge $t5, $t6, win_found
    li $v0, 0
    jr $ra

win_found:
    li $v0, 1
    jr $ra
    
#-----------------------------------------
# in ra file

write_result:
    move $s5, $ra
    move $t5, $a0           
    # mở file
    li $v0, 13             
    la $a0, result_file     
    li $a1, 1   #only write            
    li $a2, 0 #ignore mode
    syscall
    move $s6, $v0         

    # chép board
    la $t0, board
    li $t1, 0
    
board_loop:
    li $v0, 15 #write to file
    move $a0, $s6
    move $a1, $t0
    li $a2, 1
    syscall

    li $v0, 15
    move $a0, $s6
    la $a1, space
    li $a2, 1
    syscall

    addiu $t0, $t0, 1
    addiu $t1, $t1, 1

    li $t2, 15
    rem $t3, $t1, $t2
    bnez $t3, continue_print

    li $v0, 15
    move $a0, $s6
    la $a1, newline
    li $a2, 1
    syscall

continue_print:
    li $t4, 225
    blt $t1, $t4, board_loop

    li $v0, 15
    move $a0, $s6
    la $a1, newline
    li $a2, 1
    syscall

    # ghi thông báo
    move $a0, $t5     
    jal strlen         
    move $a2, $v0     

    li $v0, 15
    move $a0, $s6      
    move $a1, $t5      
    syscall

    # đóng file
    li $v0, 16
    move $a0, $s6
    syscall

    move $ra, $s5
    jr $ra

# -----------------------------------------
#tính độ dài chính xác của chuỗi output
strlen:
    move $t0, $a0      
    li $v0, 0          

strlen_loop:
    lb $t1, 0($t0)
    beqz $t1, strlen_done
    addiu $v0, $v0, 1
    addiu $t0, $t0, 1
    j strlen_loop

strlen_done:
    jr $ra
