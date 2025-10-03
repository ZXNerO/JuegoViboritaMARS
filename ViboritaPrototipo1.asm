.data
	#resevar espacio para el bitmap
	bitmap: .space 16384					#64*64*4pixels

	#coordenadas y tamaño actual de la serpiente
	serpiente_X: .word 32, 31, 30, 0, 0, 0, 0, 0, 0, 0	#se escala por 31*8=248 el bitmap es de resolucion 512x512 pero cada bit 
								#tiene un tamaño de 8*8 para apreciar mejor las cosas
	serpiente_Y: .word 32, 32, 32, 0, 0, 0, 0, 0, 0, 0
	longitudActual: .word 3					#tamaño inicial de la serpiente
	
	#coordenadas y estado de la comida 4*4
	comida_X: .word 0				
	comida_Y: .word 0
	hayComida: .word 0					#0=no hay comida, 1=hay comida
	
	#configuracion juego
	velocidad: .word 5
	direccion: .word 0					#0=derecha, 1=arriba, 2=izquierda, 3=abajo
	
	#tamaño de la matriz donde se juega
	matrizLongitud: .word 64
	
	#colores del bitmap
	color_cabeza:   .word 0x00FF0000                      # Rojo (cabeza y cuerpo)
    	color_cola:   .word 0x0000FF00                        # Verde (cola)
    	color_comida:   .word 0x00FFFF00                      # Amarillo (comida)
    	
    	#termina partida
    	continua: .word 1					#0=termina, 1=continua
    	
.text
main:
	# Inicializar serpiente y comida
	jal dibujar_serpiente
	jal generar_comida
	# Bucle principal
	game_loop:
	    	jal delay
	    	jal limpiar_pantalla
	    	jal leer_teclado
    		jal verificar_colision        # <-- DEBE IR ANTES DE verificar_colision, porque debe validar la ubicacion actual, antes de mover
	    	jal mover_serpiente
	    	jal dibujar_serpiente         # <-- Puede intentar dibujar fuera del bitmap si no
    		jal generar_comida
    		
    		lw $t0, continua
    		beqz $t0, finPartida		#si continua es 0, el juego termina
    		j game_loop
    finPartida:
        li $v0, 10         # Terminar programa
        syscall


dibujar_serpiente:
	
	la $s0, serpiente_X	#obtiene la direccion de memoria donde empieza el vector
	la $s1, serpiente_Y
	lw $t1, longitudActual	#obtiene el tamaño actual de la vibora
	li $t0, 0             	#contador 0=cabeza

	loop_dibujo:
		bge $t0, $t1, fin_dibujo	#contador >= longitud finaliza dibujar_serpiente

		# Cargar coordenadas
		sll $t2, $t0, 2   # Offset (i * 4)
		add $t3, $s0, $t2 # $t2 es la direccion de la serpiente_X[i]
		lw $s2, 0($t3)    # serpiente_X[i]
		add $t4, $s1, $t2 # $t3 es la direccion de la serpiente_Y[i]
		lw $s3, 0($t4)    # serpiente_Y[i]

		# Elegir color (cabeza o cuerpo/cola)
		beqz $t0, es_cabeza	#beqz -> Si contador $t3 == 0 entonces es la cabeza primero
		lw $t4, color_cola	#sino entonces almacenamos el valor del color de cola y lo almacenamos como parametro2
		j dibujar_bloque	#ejecutamos dibujar_bloque
		es_cabeza:
			lw $t4, color_cabeza	#almacenamos parametro2 como color de color de cabeza 
		dibujar_bloque:
			li $t2, 64
			li $t3, 4
			mul $s3, $s3, $t2	#(coordenada_Y*64)
			add $s3, $s3, $s2	#(coordenada_Y+coordenada_X)
			mul $s3, $s3, $t3	#(resultado*4)
			addi $s3, $s3, 0x10010000	#(sumamos la direccion obtenida a la direccion inicial del bitmap)
			
			sw $t4, 0($s3)		#asignamos el color $t4 en la direccion $s3
			
		addi $t0, $t0, 1
		j loop_dibujo
	fin_dibujo:
        	jr $ra	#sale o retorna de la funcion dibujar serpiente
        
generar_comida:
	lw $t0, hayComida
	beq $t0, 1, dibujar_comida

	li $v0, 42
	li $a0, 0
	li $a1, 63
	syscall
	move $t0, $a0
	sw $t0, comida_X	#me olvide de almacenar la coordenada, que idiota

	li $v0, 42
	li $a0, 0
	li $a1, 63
	syscall
	move $t1, $a0            # Y base
	sw $t1, comida_Y

	li $t2, 64
	li $t3, 4
	lw $t4, color_comida
	mul $t1, $t1, $t2
	add $t1, $t1, $t0
	mul $t1, $t1, $t3
	addi $t1, $t1, 0x10010000
	lw $s0, 0($t1)
	bne $s0, 0x00000000, generar_comida
	sw $t4, 0($t1)
	li $t0, 1
	sw $t0, hayComida
	j terminar_dibujar_comida
	dibujar_comida:
		lw $t1, comida_X
		lw $t2, comida_Y
		lw $t4, color_comida
		# Cálculo de posición (igual que en generar_comida)
		li $t3, 64
		li $t5, 4
		mul $t2, $t2, $t3
		add $t2, $t2, $t1
		mul $t2, $t2, $t5
		addi $t2, $t2, 0x10010000
    
		sw $t4, 0($t2)  # Dibujar comida
	terminar_dibujar_comida:
		jr $ra

leer_teclado:
	li $t0, 0xFFFF0004
	lw $t1, direccion	#obtiene valor de direccion
	lw $t0, 0($t0)		#obtener ultimo caracter en 0xFFFF0004 osea el MMIO
	beqz $t0, fin_lectura	# si aun no presiono una tecla
	
	beq $t1, 0, validar_derecha	#para evitar ir al lado contrario
	beq $t1, 1, validar_arriba
	beq $t1, 2, validar_izquierda
	beq $t1, 3, validar_abajo
    
    	validar_derecha:
    		beq $t0, 119, set_arriba	#0x00000077 es 119
    		beq $t0, 115, set_abajo		#0x00000073 es 115
    		j fin_lectura			# Si no es una tecla válida, ignorar
    	validar_arriba:
    		beq $t0, 100, set_derecha	#el valor de entrada es 0x00000064 y esto es 100 en entero decimal
    		beq $t0, 97, set_izquierda	#0x00000061 es 97
    		j fin_lectura
    	validar_izquierda:
    		beq $t0, 119, set_arriba	#0x00000077 es 119
    		beq $t0, 115, set_abajo		#0x00000073 es 115
    		j fin_lectura
    	validar_abajo:
    		beq $t0, 100, set_derecha	#el valor de entrada es 0x00000064 y esto es 100 en entero decimal
    		beq $t0, 97, set_izquierda	#0x00000061 es 97
    		j fin_lectura          
	set_derecha:
		li $t0, 0
		sw $t0, direccion
		j fin_lectura
	set_arriba:
		li $t0, 1
		sw $t0, direccion
		j fin_lectura
	set_izquierda:
		li $t0, 2
		sw $t0, direccion
		j fin_lectura
	set_abajo:
		li $t0, 3
		sw $t0, direccion
		j fin_lectura
	fin_lectura:
	 	jr $ra

mover_serpiente:
	# Cargar datos iniciales
	lw $s0, longitudActual       # $s0 = longitud
	lw $t0, direccion            # $t0 = dirección
	la $s1, serpiente_X          # $s1 = base X
	la $s2, serpiente_Y          # $s2 = base Y

	# 1. Mover la cabeza según dirección
	lw $t1, 0($s1)               # Cargar X cabeza
	lw $t2, 0($s2)               # Cargar Y cabeza
    
	# Guardar posición ORIGINAL de la cabeza (para segmento 1)
	move $t4, $t1                # $t4 = X original cabeza
	move $t5, $t2                # $t5 = Y original cabeza

	# Actualizar posición de la cabeza (moverla)
	beq $t0, 0, derecha          # 0 = derecha
	beq $t0, 1, arriba           # 1 = arriba
	beq $t0, 2, izquierda        # 2 = izquierda
	beq $t0, 3, abajo            # 3 = abajo

	derecha:
		beq $t1, 63, teletransporte_izquierda
		addi $t1, $t1, 1             # X + 1
		j guardar_cabeza
	arriba:
		beq $t2, 0, teletransporte_abajo
		addi $t2, $t2, -1            # Y - 1
		j guardar_cabeza
	izquierda:
		beq $t1, 0, teletransporte_derecha
		addi $t1, $t1, -1            # X - 1
		j guardar_cabeza
	abajo:
		beq $t2, 63, teletransporte_arriba
		addi $t2, $t2, 1             # Y + 1
		j guardar_cabeza
		
	teletransporte_izquierda:
		li $t1, 0
		j guardar_cabeza
	teletransporte_abajo:
		li $t2, 63
		j guardar_cabeza
	teletransporte_derecha:
		li $t1, 63
		j guardar_cabeza
	teletransporte_arriba:
		li $t2, 0
		j guardar_cabeza
	guardar_cabeza:
		sw $t1, 0($s1)               # Guardar nueva X cabeza
		sw $t2, 0($s2)               # Guardar nueva Y cabeza

		# 2. Mover el cuerpo (segmentos)
		li $t0, 1                    # Empezar con segmento 1
	loop_cuerpo:
		bge $t0, $s0, fin_movimiento
    
		# Calcular dirección actual del segmento
		sll $t3, $t0, 2              # Offset = índice * 4
		add $t6, $s1, $t3             # Dirección X segmento
		add $t7, $s2, $t3             # Dirección Y segmento
    
		# Guardar posición ACTUAL del segmento (para el siguiente)
		lw $t8, 0($t6)                # X actual segmento
		lw $t9, 0($t7)                # Y actual segmento
		move $s6, $t8			#lo guardamos por si hay un nuevo segmento al comer la comida asi le asignamos
		move $s7, $t9			#a ese nuevo segmento estos valores
    
		# Mover segmento a posición ANTERIOR (guardada en $t4/$t5)
		sw $t4, 0($t6)                # X anterior → segmento actual
		sw $t5, 0($t7)                # Y anterior → segmento actual
    
		# Actualizar $t4/$t5 para siguiente iteración
		move $t4, $t8                 # Ahora X actual será el anterior
		move $t5, $t9                 # Ahora Y actual será el anterior		
    
		addi $t0, $t0, 1              # Siguiente segmento
		j loop_cuerpo

	fin_movimiento:
		jr $ra
    
verificar_colision:
	la $t8, serpiente_X
	la $t9, serpiente_Y
	lw $t0, 0($t8)		#coordenada actual de la cabeza solo necesitamos los valores
	lw $t1, 0($t9)
	
	verificar_colision_comida:	#vamos a recorrer los valores de la comida y comparar si es igual al valores de cabeza
		lw $t8, comida_X
		lw $t9, comida_Y
		beq $t8, $t0, verificar_comida_Y	#cabeza esta en coordenada de comida
		j verificar_colision_segmento	
		verificar_comida_Y:
			beq $t9, $t1, confirmar_colision_comida	
	verificar_colision_segmento:
		li $t2, 3	#la cabeza solo puede chocar a partir del 4 segmento
		lw $t7, longitudActual
		la $t8, serpiente_X
		la $t9, serpiente_Y
		loop_colision_segmento:
			bge $t2, $t7, fin_verificar_colision
			sll $t3, $t2, 2
			add $t4, $t8, $t3
			add $t5, $t9, $t3
			lw $s0, 0($t4)
			lw $s1, 0($t5)
			beq $s0, $t0, verificar_segmento_Y
			addi $t2, $t2, 1
			j loop_colision_segmento
			
			verificar_segmento_Y:
				beq $s1, $t1, confirmar_colision_segmento
				addi $t2, $t2, 1
				j loop_colision_segmento
			
	confirmar_colision_comida:	#hayComida = 0, aumento longitud + 1 y asignar valor a nuevo segmento
		la $t8, serpiente_X 
		la $t9, serpiente_Y
		li $t2, 0
		sw $t2, hayComida
		lw $t7, longitudActual
		beq $t7, 10, verificar_colision_segmento	#limite de tamaño es 10 para la serpiente
		addi $t7, $t7, 1
		sw $t7, longitudActual
		li $t2, 0
			loop_nuevo_segmento:
				bge $t0, $t7, verificar_colision_segmento
				sll $t3, $t2, 2
				add $t4, $t8, $t3
				add $t5, $t9, $t3
				lw $s0, 0($t4)
				lw $s1, 0($t5)
				beq $s0, 0, asignar_nuevo_segmento	#si coord_X = 0 entonces se le asigna el valor guardado de ultimo segmento que se movio
				addi $t2, $t2, 1
				j loop_nuevo_segmento
	
			asignar_nuevo_segmento:
				sw $s6, 0($t4)		#se agrega un nuevo segmento donde es coordenada es 0
				sw $s7, 0($t5)
				j verificar_colision_segmento
	
	confirmar_colision_segmento:
		li $t2, 0
		sw $t2, continua
		j fin_verificar_colision
	
	fin_verificar_colision:
		jr $ra
    
limpiar_pantalla:
	li $t0, 0	#contador
	la $t8, serpiente_X
	la $t9, serpiente_Y
	lw $t6, longitudActual
	loop_limpiar_serpiente:
		bge $t0, $t6, limpiar_comida
		sll $t1, $t0, 2
		add $t2, $t8, $t1
		add $t3, $t9, $t1
		lw $t4, 0($t2)
		lw $t5, 0($t3)
		#limpiar
		li $t1, 64
		li $t2, 4
		li $t3, 0x00000000
		mul $t5, $t5, $t1
		add $t5, $t5, $t4
		mul $t5, $t5, $t2
		addi $t5, $t5, 0x10010000
		sw $t3, 0($t5)	#borra segmento actual de vibora
		addi $t0, $t0, 1
		j loop_limpiar_serpiente
	limpiar_comida:
		lw $t0, hayComida
		beq $t0, 1, finalizar_limpiar_pantalla
		lw $t8, comida_X
		lw $t9, comida_Y
		li $t1, 64
		li $t2, 4
		li $t3, 0x00000000
		mul $t9, $t9, $t1
		add $t9, $t9, $t8
		mul $t9, $t9, $t2
		addi $t9, $t9, 0x10010000
		sw $t3, 0($t9)	#limpiamos la comida si fue consumida
	finalizar_limpiar_pantalla:
		jr $ra

delay:
    li $v0, 32
    li $a0, 50      # 50ms (ajusta este valor según necesites)
    syscall
    jr $ra
