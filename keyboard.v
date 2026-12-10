module keyboard (
    input clk,           // input 50 MHz clk
    input ps_clk,        // ps2 clock
    input ps_data,       // ps2 data
    output reg [9:0] gpio,   // 40 pin header
    output [10:0] data_out,  // Expose data register
    output valid_out     // Expose valid signal
);
    reg [7:0] counter;
    reg [10:0] data;
    reg valid;
    
    // Expose internal signals
    assign data_out = data;
    assign valid_out = valid;
    
    // PS/2 clock edge detection (synchronize to system clock if needed)
    always @ (negedge ps_clk) begin
        if (counter >= 8'd10) begin
            counter <= 0;
            valid <= 1'b1;  // Frame complete
        end
        else begin
            counter <= counter + 1'b1;
            valid <= 1'b0;
            
            // Shift in data
            data[counter] <= ps_data;
        end
    end
    
    // 40 pin header signal for scope
    always @(*) begin
        gpio[0] = valid;
        gpio[1] = ps_clk;
        gpio[2] = ps_data;
        gpio[3] = (counter == 0);
        gpio[4] = (counter >= 8'd10);
        gpio[5] = counter[0];
        gpio[6] = counter[1];
        gpio[7] = counter[2];
        gpio[8] = counter[3];
        gpio[9] = counter[4];
    end
endmodule