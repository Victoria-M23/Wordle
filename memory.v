module memory(Clk, newRound, correctWord);
	input Clk;
	input newRound;
	output [24:0] correctWord;


    //wire [24:0] DataIn;

    wire [5:0] LFSR_Random_Address;   
    wire [24:0] DataOut;           
    
    LFSR Random_Address_Generator (
        .newRound(newRound),   
        .seed(LFSR_Random_Address)
    );


    ram32x25 U1(
        .address(LFSR_Random_Address),
        .clock(Clk),
        .data(25'b0),
        .wren(1'b0),
        .q(DataOut)
    );
    
  
    //assign LEDR[5:0] = LFSR_Random_Address;
    //assign LEDR[9:6] = DataOut[3:0];
	 
	 //dataOut is the correct letter
	 assign correctWord = DataOut;
	
endmodule

//the mif file is what has the word database and is found in DESL/ECF/ram32x4.mif

//LFSR for 6 bits since we only have 64 unique values

module LFSR #(parameter INITIAL_SEED = 6'b011111) (
	input wire newRound,
	output reg [5:0] seed
);

	//6 and 5 
	wire next_bit;
	assign next_bit = seed[5] ^ seed[4];
	
	initial begin
		seed = INITIAL_SEED;
	end
	always @ (posedge newRound) begin
		seed <= {seed[5:0], next_bit};
	end

endmodule


