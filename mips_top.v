
module mips_top (
    input wire clk,
    input wire reset
);

    // Instruction and data memories
    reg [31:0] instruction_memory [0:31];
    reg [31:0] data_memory [0:31];

    // Register file
    reg [31:0] registers [0:31];

    // Program Counter
    reg [31:0] pc;

    // IF/ID pipeline registers
    reg [31:0] IF_ID_instr;
    reg [31:0] IF_ID_pc;

    // ID/EX pipeline registers
    reg [31:0] ID_EX_pc;
    reg [31:0] ID_EX_read1, ID_EX_read2;
    reg [31:0] ID_EX_imm;
    reg [4:0] ID_EX_rs, ID_EX_rt, ID_EX_rd;
    reg [5:0] ID_EX_opcode, ID_EX_funct;
    reg ID_EX_regwrite, ID_EX_memread;
    reg ID_EX_memwrite, ID_EX_memtoreg;
    reg ID_EX_alusrc, ID_EX_regdst;

    // EX/MEM pipeline registers
    reg [31:0] EX_MEM_alu_result;
    reg [31:0] EX_MEM_write_data;
    reg [4:0] EX_MEM_dest;
    reg EX_MEM_regwrite, EX_MEM_memread;
    reg EX_MEM_memwrite, EX_MEM_memtoreg;

    // MEM/WB pipeline registers
    reg [31:0] MEM_WB_mem_data;
    reg [31:0] MEM_WB_alu_result;
    reg [4:0] MEM_WB_dest;
    reg MEM_WB_regwrite, MEM_WB_memtoreg;

    // Temporary signals
    reg [31:0] forwarded_A, forwarded_B;
    reg [31:0] alu_B, alu_result;
    reg [31:0] write_back_data;
    reg [4:0] alu_dest;
    reg [3:0] alu_control;
    reg stall;

    integer i;

    // Example instruction program
    initial begin
        for (i = 0; i < 32; i = i + 1) begin
            instruction_memory[i] = 32'h00000000;
            data_memory[i] = 0;
        end

        instruction_memory[0] = 32'h2001000A; // ADDI R1,R0,10
        instruction_memory[1] = 32'h20020005; // ADDI R2,R0,5
        instruction_memory[2] = 32'h00221820; // ADD R3,R1,R2
        instruction_memory[3] = 32'h00222022; // SUB R4,R1,R2
        instruction_memory[4] = 32'hAC030000; // SW R3,0(R0)
        instruction_memory[5] = 32'h8C050000; // LW R5,0(R0)
        instruction_memory[6] = 32'h00A13020; // ADD R6,R5,R1
        instruction_memory[7] = 32'h00223824; // AND R7,R1,R2
        instruction_memory[8] = 32'h00224025; // OR R8,R1,R2
    end

    // Write Back data selection
    always @(*) begin
        if (MEM_WB_memtoreg)
            write_back_data = MEM_WB_mem_data;
        else
            write_back_data = MEM_WB_alu_result;
    end

    // Load-use hazard detection
    always @(*) begin
        stall = 0;

        if (ID_EX_memread && ID_EX_rt != 0) begin
            if (ID_EX_rt == IF_ID_instr[25:21])
                stall = 1;
            else if ((IF_ID_instr[31:26] == 0 ||
                      IF_ID_instr[31:26] == 6'b101011) &&
                      ID_EX_rt == IF_ID_instr[20:16])
                stall = 1;
        end
    end

    // Data forwarding
    always @(*) begin
        forwarded_A = ID_EX_read1;
        forwarded_B = ID_EX_read2;

        if (EX_MEM_regwrite && !EX_MEM_memtoreg &&
            EX_MEM_dest != 0 && EX_MEM_dest == ID_EX_rs)
            forwarded_A = EX_MEM_alu_result;
        else if (MEM_WB_regwrite &&
                 MEM_WB_dest != 0 && MEM_WB_dest == ID_EX_rs)
            forwarded_A = write_back_data;

        if (EX_MEM_regwrite && !EX_MEM_memtoreg &&
            EX_MEM_dest != 0 && EX_MEM_dest == ID_EX_rt)
            forwarded_B = EX_MEM_alu_result;
        else if (MEM_WB_regwrite &&
                 MEM_WB_dest != 0 && MEM_WB_dest == ID_EX_rt)
            forwarded_B = write_back_data;
    end

    // ALU input selection
    always @(*) begin
        if (ID_EX_alusrc)
            alu_B = ID_EX_imm;
        else
            alu_B = forwarded_B;
    end

    // ALU operation
    always @(*) begin
        alu_result = 0;
        alu_control = 4'b0000;

        if (ID_EX_opcode == 0) begin
            case (ID_EX_funct)
                6'h20: alu_control = 4'b0000; // ADD
                6'h22: alu_control = 4'b0001; // SUB
                6'h24: alu_control = 4'b0010; // AND
                6'h25: alu_control = 4'b0011; // OR
                default: alu_control = 4'b0000;
            endcase
        end
        else begin
            alu_control = 4'b0000; // ADD for ADDI, LW, SW
        end

        case (alu_control)
            4'b0000: alu_result = forwarded_A + alu_B;
            4'b0001: alu_result = forwarded_A - alu_B;
            4'b0010: alu_result = forwarded_A & alu_B;
            4'b0011: alu_result = forwarded_A | alu_B;
            default: alu_result = 0;
        endcase
    end

    // Destination register selection
    always @(*) begin
        if (ID_EX_regdst)
            alu_dest = ID_EX_rd;
        else
            alu_dest = ID_EX_rt;
    end

    // Five-stage pipeline
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            pc <= 0;

            IF_ID_instr <= 0;
            IF_ID_pc <= 0;

            ID_EX_pc <= 0;
            ID_EX_read1 <= 0;
            ID_EX_read2 <= 0;
            ID_EX_imm <= 0;
            ID_EX_rs <= 0;
            ID_EX_rt <= 0;
            ID_EX_rd <= 0;
            ID_EX_opcode <= 0;
            ID_EX_funct <= 0;
            ID_EX_regwrite <= 0;
            ID_EX_memread <= 0;
            ID_EX_memwrite <= 0;
            ID_EX_memtoreg <= 0;
            ID_EX_alusrc <= 0;
            ID_EX_regdst <= 0;

            EX_MEM_alu_result <= 0;
            EX_MEM_write_data <= 0;
            EX_MEM_dest <= 0;
            EX_MEM_regwrite <= 0;
            EX_MEM_memread <= 0;
            EX_MEM_memwrite <= 0;
            EX_MEM_memtoreg <= 0;

            MEM_WB_mem_data <= 0;
            MEM_WB_alu_result <= 0;
            MEM_WB_dest <= 0;
            MEM_WB_regwrite <= 0;
            MEM_WB_memtoreg <= 0;

            for (i = 0; i < 32; i = i + 1)
                registers[i] <= 0;
        end
        else begin

            // WB - Write Back
            if (MEM_WB_regwrite && MEM_WB_dest != 0)
                registers[MEM_WB_dest] <= write_back_data;

            registers[0] <= 0;

            // MEM - Memory Access
            if (EX_MEM_memwrite)
                data_memory[EX_MEM_alu_result[6:2]]
                    <= EX_MEM_write_data;

            MEM_WB_mem_data <=
                data_memory[EX_MEM_alu_result[6:2]];

            MEM_WB_alu_result <= EX_MEM_alu_result;
            MEM_WB_dest <= EX_MEM_dest;
            MEM_WB_regwrite <= EX_MEM_regwrite;
            MEM_WB_memtoreg <= EX_MEM_memtoreg;

            // EX - Execute
            EX_MEM_alu_result <= alu_result;
            EX_MEM_write_data <= forwarded_B;
            EX_MEM_dest <= alu_dest;
            EX_MEM_regwrite <= ID_EX_regwrite;
            EX_MEM_memread <= ID_EX_memread;
            EX_MEM_memwrite <= ID_EX_memwrite;
            EX_MEM_memtoreg <= ID_EX_memtoreg;

            // ID - Instruction Decode
            if (stall) begin
                ID_EX_regwrite <= 0;
                ID_EX_memread <= 0;
                ID_EX_memwrite <= 0;
                ID_EX_memtoreg <= 0;
                ID_EX_alusrc <= 0;
                ID_EX_regdst <= 0;
            end
            else begin
                ID_EX_pc <= IF_ID_pc;
                ID_EX_read1 <= registers[IF_ID_instr[25:21]];
                ID_EX_read2 <= registers[IF_ID_instr[20:16]];
                ID_EX_imm <=
                    {{16{IF_ID_instr[15]}}, IF_ID_instr[15:0]};

                ID_EX_rs <= IF_ID_instr[25:21];
                ID_EX_rt <= IF_ID_instr[20:16];
                ID_EX_rd <= IF_ID_instr[15:11];
                ID_EX_opcode <= IF_ID_instr[31:26];
                ID_EX_funct <= IF_ID_instr[5:0];

                ID_EX_regwrite <= 0;
                ID_EX_memread <= 0;
                ID_EX_memwrite <= 0;
                ID_EX_memtoreg <= 0;
                ID_EX_alusrc <= 0;
                ID_EX_regdst <= 0;

                case (IF_ID_instr[31:26])
                    6'b000000: begin // R-type
                        ID_EX_regwrite <= 1;
                        ID_EX_regdst <= 1;
                    end

                    6'b001000: begin // ADDI
                        ID_EX_regwrite <= 1;
                        ID_EX_alusrc <= 1;
                    end

                    6'b100011: begin // LW
                        ID_EX_regwrite <= 1;
                        ID_EX_memread <= 1;
                        ID_EX_memtoreg <= 1;
                        ID_EX_alusrc <= 1;
                    end

                    6'b101011: begin // SW
                        ID_EX_memwrite <= 1;
                        ID_EX_alusrc <= 1;
                    end

                    default: begin
                        ID_EX_regwrite <= 0;
                    end
                endcase
            end

            // IF - Instruction Fetch
            if (!stall) begin
                IF_ID_instr <= instruction_memory[pc[6:2]];
                IF_ID_pc <= pc;
                pc <= pc + 4;
            end
        end
    end

endmodule
