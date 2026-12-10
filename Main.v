module wordle(
    input CLOCK_50,
    input [9:0] SW,
    input [3:0] KEY,
    input ps_clk,
    input ps_data,
    output [9:0] LEDR,
    output [7:0] VGA_R, VGA_G, VGA_B,
    output VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK
);

    parameter SCALE = 5;
    

    reg [24:0] guess_letters [0:5]; 
    reg [9:0]  guess_status [0:5];  
    reg [2:0] current_guess_row = 0; 
    

    reg [24:0] typed_letters;
    reg [4:0]  letter_count = 0;
    

    reg [2:0] drawing_row; 
    integer i;
    reg in_break_code = 0;
    
    // Keyboard state machine
    reg kb_state;
    parameter KB_IDLE = 0, KB_WAIT_DONE = 1;

    // End Game Logic
    reg game_over = 0;
    reg screen_cleared = 0;
    reg doing_clear_pass = 0;
    
    //Message Bitmaps
    wire [24:0] win_msg  = {5'd26, 5'd13, 5'd8,  5'd22, 5'd26}; // " WIN "
    wire [24:0] fail_msg = {5'd26, 5'd11, 5'd8,  5'd0,  5'd5};  // "FAIL "
	 //on next line of fail, display correct_word[24:0]

    // Set initial power-on state
    initial begin
        for (i = 0; i < 6; i = i + 1) begin
            guess_letters[i] = {5{5'd26}};
            guess_status[i] = 10'd0;
        end
        typed_letters = {5{5'd26}};
        kb_state = KB_IDLE;
        current_guess_row = 0;
        letter_count = 0;
        game_over = 0;
        screen_cleared = 0;
        doing_clear_pass = 0;
    end
    
    
    // Wire to hold the correct word from memory
    wire [24:0] correct_word; 
    
    // Instantiate Memory Module
    // We use !KEY[0] so the word changes when you PRESS the reset button
    memory m1(
        .Clk(CLOCK_50),
        .newRound(!KEY[0]), 
        .correctWord(correct_word)
    );
    

    
    // Win Detection
    wire is_win = (letter_Status[9:8] == GREEN) && (letter_Status[7:6] == GREEN) && 
                  (letter_Status[5:4] == GREEN) && (letter_Status[3:2] == GREEN) && 
                  (letter_Status[1:0] == GREEN);

    // Dynamic Data Selection for Drawing
    wire [24:0] letters_to_draw;
    assign letters_to_draw = (drawing_row == 7) ? correct_word :
										(drawing_row == 6) ? (is_win ? win_msg : fail_msg) :
                             (drawing_row == current_guess_row) ? typed_letters : 
                             guess_letters[drawing_row];
    
    wire [4:0] letter_0 = letters_to_draw[4:0];
    wire [4:0] letter_1 = letters_to_draw[9:5];
    wire [4:0] letter_2 = letters_to_draw[14:10];
    wire [4:0] letter_3 = letters_to_draw[19:15];
    wire [4:0] letter_4 = letters_to_draw[24:20];
     
    // Keyboard interface
    wire [10:0] kb_data;
    wire kb_valid;
    wire [7:0] scancode;
    wire [4:0] current_letter_index;
    wire letter_valid;
    wire is_delete;
    wire is_enter;
    
    // Letter matrix
    wire [139:0] current_letter_matrix_flat;
     
    // VGA signals
    reg [9:0] x,y;
    reg write;
     
    // X offsets
    wire [9:0] x_offset_0 = 10'd70;
    wire [9:0] x_offset_1 = 10'd170;
    wire [9:0] x_offset_2 = 10'd270;
    wire [9:0] x_offset_3 = 10'd370;
    wire [9:0] x_offset_4 = 10'd470;
     
    // Drawing state machine
    reg [2:0] letter_counter;
    reg [3:0] row_counter;
    reg [3:0] col_counter;
    reg [2:0] scale_x, scale_y;
    reg [1:0] state;
    parameter IDLE = 2'b00, DRAW = 2'b01, NEXT_PIXEL = 2'b10;
     
    // Keyboard state
    reg [7:0] last_scancode;
    reg key_pressed;
    reg [10:0] last_kb_data;
     
    // Current drawing variables
    reg [4:0] current_drawing_letter;
    reg [9:0] current_x_offset;
     
    // Instantiate keyboard module
    keyboard kb_inst(
        .clk(CLOCK_50),
        .ps_clk(ps_clk),
        .ps_data(ps_data),
        .gpio(),
        .data_out(kb_data),
        .valid_out(kb_valid)
    );
 
    //keyboard checking
    wire [14:0] letter_Status;
    wire done;

    // Select which set of *colors* to use
    wire [9:0] status_to_use = guess_status[drawing_row];

    // Extract letter colors
    wire [1:0] letter1Color = status_to_use[1:0];
    wire [1:0] letter2Color = status_to_use[3:2];
    wire [1:0] letter3Color = status_to_use[5:4];
    wire [1:0] letter4Color = status_to_use[7:6];
    wire [1:0] letter5Color = status_to_use[9:8];
     
    reg [1:0] current_letter_color;
     
    // Color definitions
    parameter GREEN = 2'b00;
    parameter RED = 2'b01;
    parameter YELLOW = 2'b10;
     
    // Select current letter color
    always @(*) begin
        case(letter_counter)
            3'd0: current_letter_color = letter1Color;
            3'd1: current_letter_color = letter2Color;
            3'd2: current_letter_color = letter3Color;
            3'd3: current_letter_color = letter4Color;
            3'd4: current_letter_color = letter5Color;
            default: current_letter_color = RED;
        endcase
    end
 
    // Extract scancode
    assign scancode = kb_data[8:1];
     
    // Convert scancode to letter index
    keyboard_to_letter k2l(
        .scancode(scancode),
        .letter_index(current_letter_index),
        .valid(letter_valid),
        .is_delete(is_delete),
        .is_entered(is_enter)
    );
     
    // Get letter matrix
    letter_matrix lm(
        .letter_index(current_drawing_letter),
        .matrix_flat(current_letter_matrix_flat)
    );
 
    // Check module instance
    check c(
        .is_enter(is_enter && (kb_state == KB_IDLE) && !game_over),
        .clock(CLOCK_50), 
        .correct(correct_word), 
        .letters(typed_letters), 
        .correctLetters(letter_Status),
        .done(done)
    );
     
    // Select current drawing letter
    always @(*) begin
        case(letter_counter)
            3'd0: current_drawing_letter = letter_0;
            3'd1: current_drawing_letter = letter_1;
            3'd2: current_drawing_letter = letter_2;
            3'd3: current_drawing_letter = letter_3;
            3'd4: current_drawing_letter = letter_4;
            default: current_drawing_letter = 5'd26;
        endcase
    end
     
    // Select current x offset
    always @(*) begin
        case(letter_counter)
            3'd0: current_x_offset = x_offset_0;
            3'd1: current_x_offset = x_offset_1;
            3'd2: current_x_offset = x_offset_2;
            3'd3: current_x_offset = x_offset_3;
            3'd4: current_x_offset = x_offset_4;
            default: current_x_offset = 10'd0;
        endcase
    end
     
    // Extract current pixel from matrix
    wire current_pixel = current_letter_matrix_flat[139 - (row_counter * 14) - col_counter];
     
    // Keyboard input handler
    always @(posedge CLOCK_50) begin
        if (!KEY[0]) begin 
            letter_count <= 0;
            typed_letters <= {5{5'd26}}; 
            current_guess_row <= 0;
            last_kb_data <= 11'h000;
            key_pressed <= 0;
            in_break_code <= 0;
            kb_state <= KB_IDLE;
            game_over <= 0;
            
            for (i = 0; i < 6; i = i + 1) begin
                guess_letters[i] <= {5{5'd26}};
                guess_status[i] <= 10'd0;
            end
        end
        else begin
            
            case (kb_state)
            
                KB_IDLE: begin 
                    if (!game_over) begin
                        if (kb_valid && (kb_data != last_kb_data)) begin
                            last_kb_data <= kb_data; 
                            
                            if (scancode == 8'hF0) begin
                                in_break_code <= 1; 
                            end
                            else if (in_break_code) begin
                                in_break_code <= 0; 
                            end
                            else begin 
                                key_pressed <= 1; 

                                if (is_enter && letter_count == 5 && current_guess_row < 6) begin
                                    kb_state <= KB_WAIT_DONE;
                                end
                                else if (is_delete && letter_count > 0) begin
                                    letter_count <= letter_count - 1;
                                    case(letter_count - 1)
                                        3'd0: typed_letters[4:0]   <= 5'd26;
                                        3'd1: typed_letters[9:5]   <= 5'd26;
                                        3'd2: typed_letters[14:10] <= 5'd26;
                                        3'd3: typed_letters[19:15] <= 5'd26;
                                        3'd4: typed_letters[24:20] <= 5'd26;
                                    endcase
                                end
                                else if (letter_valid && !is_delete && !is_enter && letter_count < 5) begin
                                    case(letter_count)
                                        3'd0: typed_letters[4:0]   <= current_letter_index;
                                        3'd1: typed_letters[9:5]   <= current_letter_index;
                                        3'd2: typed_letters[14:10] <= current_letter_index;
                                        3'd3: typed_letters[19:15] <= current_letter_index;
                                        3'd4: typed_letters[24:20] <= current_letter_index;
                                    endcase
                                    letter_count <= letter_count + 1;
                                end
                            end
                        end 
                        else if (!kb_valid) begin
                            key_pressed <= 0;
                            last_kb_data <= 11'h000;
                        end
                        
                        // Backspace with KEY[1]
                        if (!KEY[1] && letter_count > 0) begin
                            letter_count <= letter_count - 1;
                            case(letter_count - 1)
                                3'd0: typed_letters[4:0] <= 5'd26;
                                3'd1: typed_letters[9:5] <= 5'd26;
                                3'd2: typed_letters[14:10] <= 5'd26;
                                3'd3: typed_letters[19:15] <= 5'd26;
                                3'd4: typed_letters[24:20] <= 5'd26;
                            endcase
                        end
                    end 
                end 
                
                KB_WAIT_DONE: begin 
                    if (done) begin
                        guess_letters[current_guess_row] <= typed_letters;
                        guess_status[current_guess_row] <= letter_Status[9:0];
                        current_guess_row <= current_guess_row + 1;
                        
                        if (is_win) begin
                            game_over <= 1; 
                        end
                        else if (current_guess_row == 5) begin 
                            game_over <= 1; 
                        end
                        
                        letter_count <= 0;
                        typed_letters <= {5{5'd26}};
                        kb_state <= KB_IDLE; 
                    end
                end 
                
            endcase
        end
    end

    // VGA drawing state machine
    reg [8:0] col;

    always @(posedge CLOCK_50) begin
        if (!KEY[0]) begin 
            state <= IDLE;
            letter_counter <= 0;
            row_counter <= 0;
            col_counter <= 0;
            scale_x <= 0;
            scale_y <= 0;
            write <= 0;
            col <= 9'b0;
            drawing_row <= 0;
            screen_cleared <= 0;
            doing_clear_pass <= 0;
        end
        else begin
            case (state)
                IDLE: begin
                    write <= 0;
                    // FIX: Ensure we do one FULL pass starting from 0 to clear the screen
                    if (game_over && !screen_cleared) begin
                        doing_clear_pass <= 1;
                        drawing_row <= 0; // Force start from top
                    end else if (game_over && screen_cleared) begin
                        doing_clear_pass <= 0;
                        drawing_row <= 6; // Skip to message
                    end else begin
                        doing_clear_pass <= 0;
                        drawing_row <= 0;
                    end
                    
                    letter_counter <= 0;
                    row_counter <= 0;
                    col_counter <= 0;
                    scale_x <= 0;
                    scale_y <= 0;
                    state <= DRAW;
                end
                
                DRAW: begin
                    write <= 1;
                    x <= current_x_offset + col_counter * SCALE + scale_x;
                    
                    if (drawing_row == 6) begin
                        y <= row_counter * SCALE + scale_y + 200; 
                    end
						  else if (drawing_row == 7) begin
                        y <= row_counter * SCALE + scale_y + 260; // Correct Word (Below Message)
                    end
                    else begin
                        y <= row_counter * SCALE + scale_y + drawing_row*60 + 30; 
                    end
                
                    if (game_over) begin
                        if (drawing_row == 6 || drawing_row == 7) begin
                             // Message Row
                             if (current_pixel && (current_drawing_letter != 5'd26)) 
                                col <= 9'b111111111; 
                             else               
                                col <= 9'b000000000; 
                        end
                        else begin
                             // Grid Row: Force Black
                             col <= 9'b000000000; 
                        end
                    end
                    else begin
                        if (current_pixel) begin
                            col <= 9'b111111111; 
                        end
                        else begin
                            if (drawing_row < current_guess_row) begin
                                case(current_letter_color)
                                    GREEN:  col <= 9'b000111000;
                                    RED:    col <= 9'b111000000;
                                    YELLOW: col <= 9'b111111000;
                                    default: col <= 9'b000000000;
                                endcase
                            end
                            else begin
                                col <= 9'b000000000;
                            end
                        end
                    end
                    
                    state <= NEXT_PIXEL;
                end
                        
                NEXT_PIXEL: begin
                    write <= 0;
                    if (scale_x < SCALE - 1) begin
                        scale_x <= scale_x + 1;
                        state <= DRAW;
                    end
                    else if (scale_y < SCALE - 1) begin
                        scale_x <= 0;
                        scale_y <= scale_y + 1;
                        state <= DRAW;
                    end
                    else if (col_counter < 13) begin
                        scale_x <= 0; scale_y <= 0;
                        col_counter <= col_counter + 1;
                        state <= DRAW;
                    end
                    else if (row_counter < 9) begin
                        scale_x <= 0; scale_y <= 0; col_counter <= 0;
                        row_counter <= row_counter + 1;
                        state <= DRAW;
                    end
                    else if (letter_counter < 4) begin 
                        scale_x <= 0; scale_y <= 0; col_counter <= 0; row_counter <= 0;
                        letter_counter <= letter_counter + 1;
                        state <= DRAW;
                    end
                    // Loop 0-6 if game over, 0-5 if running
                    else if (drawing_row < (game_over ? (is_win ? 6 : 7) : 5)) begin
                        scale_x <= 0; scale_y <= 0; col_counter <= 0; row_counter <= 0; letter_counter <= 0;
                        drawing_row <= drawing_row + 1;
                        state <= DRAW;
                    end
                    else begin
                        state <= IDLE;
                        if (game_over && doing_clear_pass) screen_cleared <= 1;
                    end
                end
                
                default: state <= IDLE;
            endcase
        end
    end
     
    // VGA Adapter
    vga_adapter VGA (
        .resetn(1'b1),
        .clock(CLOCK_50),
        .color(col),
        .x(x),
        .y(y),
        .write(write),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .VGA_HS(VGA_HS),
        .VGA_VS(VGA_VS),
        .VGA_BLANK_N(VGA_BLANK_N),
        .VGA_SYNC_N(VGA_SYNC_N),
        .VGA_CLK(VGA_CLK)
    );
     
    assign LEDR = {game_over, 2'b0, current_guess_row, letter_count, kb_valid};
     
endmodule