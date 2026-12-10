
module check(is_enter, clock, correct, letters, correctLetters, done);
    input is_enter, clock;
    input [24:0] correct; //5 letters
    input [24:0] letters; //user inputted letters
    output reg [9:0] correctLetters; //10 bits, 2 bits per letter
    output reg done;

    parameter GREEN = 2'b00, RED = 2'b01, YELLOW = 3'b10;
    
    reg processing;
    
    //Extract letters
    wire [4:0] c0 = correct[4:0];
    wire [4:0] c1 = correct[9:5];
    wire [4:0] c2 = correct[14:10];
    wire [4:0] c3 = correct[19:15];
    wire [4:0] c4 = correct[24:20];
     
    wire [4:0] l0 = letters[4:0];
    wire [4:0] l1 = letters[9:5];
    wire [4:0] l2 = letters[14:10];
    wire [4:0] l3 = letters[19:15];
    wire [4:0] l4 = letters[24:20];
    
    // Track which letters are used
    reg [4:0] c_used; //correct letters already matched
    reg [4:0] l_used; //input letters already matched
    
    //check green and yellow in two clock cycles
    initial processing = 1'b0;
    initial done = 1'b0;
    always @(posedge clock) begin
        if (is_enter && !processing) begin
            processing <= 1'b1;
            done <= 1'b0;
            c_used <= 5'b00000;
            l_used <= 5'b00000;
            
            // Initialize all to RED
            correctLetters <= 10'b0101010101;
            
            // STEP 1: Check for GREEN (exact matches)
            if (l0 == c0) begin
                correctLetters[1:0] <= GREEN;
                c_used[0] <= 1'b1;
                l_used[0] <= 1'b1;
            end
            if (l1 == c1) begin
                correctLetters[3:2] <= GREEN;
                c_used[1] <= 1'b1;
                l_used[1] <= 1'b1;
            end
            if (l2 == c2) begin
                correctLetters[5:4] <= GREEN;
                c_used[2] <= 1'b1;
                l_used[2] <= 1'b1;
            end
            if (l3 == c3) begin
                correctLetters[7:6] <= GREEN;
                c_used[3] <= 1'b1;
                l_used[3] <= 1'b1;
            end
            if (l4 == c4) begin
                correctLetters[9:8] <= GREEN;
                c_used[4] <= 1'b1;
                l_used[4] <= 1'b1;
            end
        end
        else if (processing) begin
            // STEP 2: Check for YELLOW (letter exists elsewhere)
            // Letter 0
            if (!l_used[0]) begin
                if (!c_used[1] && l0 == c1) begin correctLetters[1:0] <= YELLOW; c_used[1] <= 1'b1; end
                else if (!c_used[2] && l0 == c2) begin correctLetters[3:2] <= YELLOW; c_used[2] <= 1'b1; end
                else if (!c_used[3] && l0 == c3) begin correctLetters[5:4] <= YELLOW; c_used[3] <= 1'b1; end
                else if (!c_used[4] && l0 == c4) begin correctLetters[7:6] <= YELLOW; c_used[4] <= 1'b1; end
            end
            // Letter 1
            if (!l_used[1]) begin
                if (!c_used[0] && l1 == c0) begin correctLetters[1:0] <= YELLOW; c_used[0] <= 1'b1; end
                else if (!c_used[2] && l1 == c2) begin correctLetters[3:2] <= YELLOW; c_used[2] <= 1'b1; end
                else if (!c_used[3] && l1 == c3) begin correctLetters[5:4] <= YELLOW; c_used[3] <= 1'b1; end
                else if (!c_used[4] && l1 == c4) begin correctLetters[7:6] <= YELLOW; c_used[4] <= 1'b1; end
            end
            // Letter 2
            if (!l_used[2]) begin
                if (!c_used[0] && l2 == c0) begin correctLetters[1:0] <= YELLOW; c_used[0] <= 1'b1; end
                else if (!c_used[1] && l2 == c1) begin correctLetters[3:2] <= YELLOW; c_used[1] <= 1'b1; end
                else if (!c_used[3] && l2 == c3) begin correctLetters[5:4] <= YELLOW; c_used[3] <= 1'b1; end
                else if (!c_used[4] && l2 == c4) begin correctLetters[7:6] <= YELLOW; c_used[4] <= 1'b1; end
            end
            // Letter 3
            if (!l_used[3]) begin
                if (!c_used[0] && l3 == c0) begin correctLetters[1:0] <= YELLOW; c_used[0] <= 1'b1; end
                else if (!c_used[1] && l3 == c1) begin correctLetters[3:2] <= YELLOW; c_used[1] <= 1'b1; end
                else if (!c_used[2] && l3 == c2) begin correctLetters[5:4] <= YELLOW; c_used[2] <= 1'b1; end
                else if (!c_used[4] && l3 == c4) begin correctLetters[7:6] <= YELLOW; c_used[4] <= 1'b1; end
            end
            // Letter 4
            if (!l_used[4]) begin
                if (!c_used[0] && l4 == c0) correctLetters[1:0] <= YELLOW; 
                else if (!c_used[1] && l4 == c1) correctLetters[3:2] <= YELLOW; 
                else if (!c_used[2] && l4 == c2) correctLetters[5:4] <= YELLOW; 
                else if (!c_used[3] && l4 == c3) correctLetters[7:6] <= YELLOW; 
            end
            
            processing <= 1'b0;
            done <= 1'b1;
        end
        else begin
            done <= 1'b0;
        end
    end

endmodule