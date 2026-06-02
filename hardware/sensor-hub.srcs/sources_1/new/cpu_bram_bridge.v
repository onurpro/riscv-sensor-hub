`timescale 1ns / 1ps

module cpu_bram_bridge(
    // FPGA Signals
    input clock,
    
    // CPU Signals
    input mem_valid,
    input mem_instr,
    input [31:0] mem_addr,
    input [31:0] mem_wdata,
    input [3:0] mem_wstrb,
    
    output reg [31:0] mem_rdata,
    output reg mem_ready,
        
    // BRAM Signals
    input [31:0] douta,
    
    output reg [31:0] addra,
    output reg [31:0] dina,
    output reg [3:0] wea,
    output reg ena
    );
    
    localparam READ_CYCLES = 4;
    reg [1:0] delay_counter;
    
    localparam IDLE = 2'b00, WRITING = 2'b01, READING = 2'b10;
    reg [1:0] state, next_state;
    
    always @(posedge clock) begin
        state <= next_state;
        
        if (state == IDLE) begin
            delay_counter <= READ_CYCLES - 1;
        end else if (state == READING) begin
            if (delay_counter > 0) begin
                delay_counter <= delay_counter -1;
            end
        end
    end
    
    always @(*) begin
        next_state = state;
        
        case (state)
            IDLE: begin
                if (!mem_valid) 
                    next_state = IDLE;
                    
                if (mem_valid && (mem_wstrb == 4'b0000)) 
                    next_state = READING;
                
                if (mem_valid && (mem_wstrb != 4'b0000))
                    next_state = WRITING;
            end
            WRITING: begin
                next_state = IDLE;
            end
            READING: begin
                if (delay_counter == 0)
                    next_state = IDLE;
                else
                    next_state = READING;
            end
            
            default: next_state = IDLE;
        endcase
    end 
   
    always @(*) begin
        ena = 1'b1;
        mem_ready = 1'b0;
        addra = 0;
        dina = 0;
        wea = 0;
        mem_rdata = 0;
        if (state == WRITING) begin
            mem_ready = 1'b1;
            addra = mem_addr;
            dina = mem_wdata;
            wea = mem_wstrb;
        end else if (state == READING) begin
            addra = mem_addr;
            mem_rdata = douta;
            if (delay_counter == 0) begin
                mem_ready = 1'b1;               
            end else begin
                mem_ready = 1'b0;
            end
        end  
    end
endmodule
