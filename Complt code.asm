
; Define Data and Bit Addresses
;TMOD    DATA    89H        	; Timer Mode Register
;TH0     DATA    8CH        	; Timer High Byte
;TL0     DATA    8AH        	; Timer Low Byte
;TR0     BIT     8CH        	; Timer Run Bit
;TF0     BIT     8DH        	; Timer Overflow Flag
;P1_0    BIT     90H        	; Limit Switch 1
;P1_1    BIT     91H        	; Limit Switch 2
;P1_2    BIT     92H        	; Emergency Switch
;P1_3    BIT     93H        	; Motor IN1
;P1_4    BIT     94H        	; Red Bulb
;P1_5    BIT     95H        	; Green Bulb
;P1_6    BIT     96H        	; Motor ENB
;P1_7    BIT     97H        	; Motor IN2
;P3_4    BIT     B4H        	; RFID1 TXD
;P3_5    BIT     B5H        	; RFID1 RXD
;P3_6    BIT     B6H        	; RFID2 TXD
;P3_7    BIT     B7H        	; RFID2 RXD
;P0_3    BIT     83H        	; Speaker
P2      EQU     0A0H       	; LCD Display Port

ORG 0000H

; Initialization
INIT:
    MOV TMOD, #01H         	; Set Timer 0 Mode 1 (16-bit Timer)
    CLR P1.3               	; Clear Motor IN1
    CLR P1.7               	; Clear Motor IN2
    SETB P1.6              	; Enable Motor (ENB Always On)
    CLR P1.4               	; Turn Off Red Bulb
    CLR P1.5               	; Turn Off Green Bulb
    MOV A, #40H            	; Initialize Parking Slots for Bikes
    MOV DPTR, #SLOT_BIKES
    MOVX @DPTR, A
    MOV A, #20H            	; Initialize Parking Slots for Other Vehicles
    MOV DPTR, #SLOT_BUSES
    MOVX @DPTR, A
    MOV DPTR, #SLOT_CARS
    MOVX @DPTR, A
    MOV DPTR, #SLOT_THREEW
    MOVX @DPTR, A
    MOV DPTR, #SLOT_VANS
    MOVX @DPTR, A
    RET

; Vehicle Detection (RFID1)
DETECT_VEHICLE:
    JB P3_4, VEHICLE_FOUND 	; Check if RFID1 Detects Vehicle
    SJMP DETECT_VEHICLE    	; Loop Until Vehicle Detected

VEHICLE_FOUND:
    SETB P1.5              		; Turn On Green Bulb
    CALL WELCOME_TONE      	; Play Welcome Tone
    CALL CARD_ACTIVATION   	; Activate Card Reader
    RET

; Welcome Tone Subroutine
WELCOME_TONE:
    MOV R0, #100           		; Duration of Welcome Tone
WELCOME_LOOP:
    CPL P0.3               		; Toggle Speaker Pin
    ACALL SHORT_DELAY      	; Frequency of Tone
    DJNZ R0, WELCOME_LOOP
    RET

; Short Delay for Tone Generation
SHORT_DELAY:
    MOV R1, #0FFH
SHORT_LOOP:
    DJNZ R1, SHORT_LOOP
    RET

; Card Reader Activation and User Input
CARD_ACTIVATION:
    MOV R0, #150           		; 15-Second Timer
CARD_WAIT:
    JB P3.4, CARD_TAPPED   		; Check if RFID Card Tapped
    JB P3.5, REG_INPUT     		; Check if Keypad Input
    DJNZ R0, CARD_WAIT     		; Decrement Timer
    CALL TIMEOUT_ACTION    	; Timeout Action
    RET

CARD_TAPPED:
    ; Code for Card Verification
    MOV DPTR, #RFID1_DATA
    MOVX A, @DPTR
    CALL VERIFY_USER       		; Call User Verification
    RET

REG_INPUT:
    ; Code for Register Number Input (Keypad)
    MOV DPTR, #KEYPAD_DATA
    MOVX A, @DPTR
    CALL VERIFY_USER       		; Call User Verification
    RET

; Timeout Action (Red Bulb and Warning Tone)
TIMEOUT_ACTION:
    SETB P1.4              		; Turn On Red Bulb
    CALL WARNING_TONE      	; Play Warning Tone
    SJMP DETECT_VEHICLE    	; Restart Detection Process

; Warning Tone Subroutine
WARNING_TONE:
    MOV R0, #200           		; Duration of Warning Tone
WARNING_LOOP:
    CPL P0.3               		; Toggle Speaker Pin
    ACALL SHORT_DELAY      	; Frequency of Tone
    DJNZ R0, WARNING_LOOP
    RET

; User Verification
VERIFY_USER:
    MOV A, R0              		; Load User Input
    CJNE A, #'A', CHECK_B  		; Check for Vehicle Type A
    MOV DPTR, #SLOT_BIKES  	; Decrement Bike Slot
    SJMP UPDATE_SLOT
CHECK_B:
    CJNE A, #'B', CHECK_C  		; Check for Vehicle Type B
    MOV DPTR, #SLOT_BUSES
    SJMP UPDATE_SLOT
CHECK_C:
    CJNE A, #'C', CHECK_D  		; Check for Vehicle Type C
    MOV DPTR, #SLOT_CARS
    SJMP UPDATE_SLOT
CHECK_D:
    CJNE A, #'D', CHECK_E  		; Check for Vehicle Type D
    MOV DPTR, #SLOT_THREEW
    SJMP UPDATE_SLOT
CHECK_E:
    CJNE A, #'E', INVALID_USER 	; Check for Vehicle Type E
    MOV DPTR, #SLOT_VANS
    SJMP UPDATE_SLOT

INVALID_USER:
    CALL WARNING_TONE      	; Invalid User Tone
    SJMP DETECT_VEHICLE    	; Restart Detection

UPDATE_SLOT:
    MOVX A, @DPTR
    DEC A                  		; Decrement Slot Count
    MOVX @DPTR, A
    CALL GATE_CONTROL      	; Proceed to Gate Control
    RET

; Gate Control
GATE_CONTROL:
    CALL OPEN_GATE         		; Open Gate
    CALL VEHICLE_ENTRY     	; Wait for Vehicle to Enter
    CALL CLOSE_GATE       		; Close Gate
    RET

; Open Gate Subroutine
OPEN_GATE:
    SETB P1.3              		; Set Motor IN1 (Clockwise)
    CLR P1.7               		; Clear Motor IN2
OPEN_LOOP:
    JB P1.0, OPEN_DONE     		; Wait for Limit Switch 1
    SJMP OPEN_LOOP
OPEN_DONE:
    RET

; Vehicle Entry Timing
VEHICLE_ENTRY:
    MOV R0, #50            		;for 5 Seconds
ENTRY_WAIT:
    DJNZ R0, ENTRY_WAIT
    RET

; Close Gate Subroutine
CLOSE_GATE:
    CLR P1.3               		; clear Motor IN1
    SETB P1.7              		; set Motor IN2 (Counterclockwise)
CLOSE_LOOP:
    JB P1.1, CLOSE_DONE    		; wait for Limit Switch 2
    SJMP CLOSE_LOOP
CLOSE_DONE:
    RET

; Emergency Handling
EMERGENCY_HANDLING:
    JB P1.2, EMERGENCY_ACTION ; Check if Emergency Switch Pressed
    RET

EMERGENCY_ACTION:
    SETB P1.4              		; Turn On Red Bulb
    CALL WARNING_TONE      	; Play Warning Tone
    CALL OPEN_ALL_GATES    	; Open All Gates
    SJMP INIT              		; Restart System After Manual Reset

; Open All Gates Subroutine
OPEN_ALL_GATES:
    SETB P1.3              		; Set Motor IN1 (Clockwise for All Gates)
    CLR P1.7               		; Clear Motor IN2
OPEN_ALL_LOOP:
    JB P1.0, GATES_OPEN    		; Wait for Limit Switch 1 for All Gates
    SJMP OPEN_ALL_LOOP
GATES_OPEN:
    RET

; Data Storage
SLOT_BIKES:     DB 40H
SLOT_BUSES:     DB 20H
SLOT_CARS:      DB 60H
SLOT_THREEW:    DB 20H
SLOT_VANS:      DB 20H
RFID1_DATA:     DB 00H
KEYPAD_DATA:    DB 00H

END
