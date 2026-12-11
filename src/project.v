
`default_nettype none

module tt_um_Rixte_Hussing (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);

    // VGA signals
    wire hsync, vsync, video_active;
    wire [9:0] pix_x, pix_y;
    reg [1:0] R, G, B;

    assign uo_out = {
        hsync, B[0], G[0], R[0],
        vsync, B[1], G[1], R[1]
    };

    assign uio_out = 8'b0;
    assign uio_oe  = 8'b0;

    wire _unused_ok = &{ena, ui_in, uio_in};

    hvsync_generator hvsync_gen (
        .clk(clk),
        .reset(~rst_n),
        .hsync(hsync),
        .vsync(vsync),
        .display_on(video_active),
        .hpos(pix_x),
        .vpos(pix_y)
    );

    // 160x120 logical resolution
    // Each pixel becomes 4x4 VGA pixels
    wire [7:0] x = pix_x[9:2];
    wire [6:0] y = pix_y[8:2];

    // Animation counter: 220 frames
    reg [7:0] frame;
    reg vsync_d;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            frame <= 0;
            vsync_d <= 1'b1;
        end else begin
            vsync_d <= vsync;

            if (vsync_d && !vsync) begin
                if (frame == 219)
                    frame <= 0;
                else
                    frame <= frame + 1'b1;
            end
        end
    end

    // Wrapping animation
    reg [5:0] left_fold;
    reg [5:0] right_fold;
    reg [5:0] bottom_fold;
    reg [5:0] top_fold;

    always @(*) begin
        left_fold   = 0;
        right_fold  = 0;
        bottom_fold = 0;
        top_fold    = 0;

        // Burger visible for first 60 frames

        // Left paper fold
        if (frame >= 60 && frame < 90)
            left_fold = frame - 60;
        else if (frame >= 90)
            left_fold = 30;

        // Right paper fold
        if (frame >= 90 && frame < 120)
            right_fold = frame - 90;
        else if (frame >= 120)
            right_fold = 30;

        // Bottom paper fold
        if (frame >= 120 && frame < 145)
            bottom_fold = frame - 120;
        else if (frame >= 145)
            bottom_fold = 25;

        // Top paper fold
        if (frame >= 145 && frame < 170)
            top_fold = frame - 145;
        else if (frame >= 170)
            top_fold = 25;
    end

    // ===================================
    // FIXED RECTANGLE FUNCTION
    // ===================================
    // Order: x, y, left, top, right, bottom

    function rect;
        input [7:0] px;
        input [6:0] py;
        input [7:0] x0;
        input [6:0] y0;
        input [7:0] x1;
        input [6:0] y1;

        begin
            rect = (px >= x0 && px < x1 &&
                    py >= y0 && py < y1);
        end
    endfunction

    // 5x7 font: H, U, S
    function [4:0] glyph;
        input [1:0] letter;
        input [2:0] row;
        begin
            glyph = 0;

            case (letter)
                0: begin // H
                    case (row)
                        0,1,2,4,5,6:
                            glyph = 5'b10001;
                        3:
                            glyph = 5'b11111;
                    endcase
                end

                1: begin // U
                    case (row)
                        0,1,2,3,4,5:
                            glyph = 5'b10001;
                        6:
                            glyph = 5'b01110;
                    endcase
                end

                2: begin // S
                    case (row)
                        0: glyph = 5'b01111;
                        1,2: glyph = 5'b10000;
                        3: glyph = 5'b01110;
                        4,5: glyph = 5'b00001;
                        6: glyph = 5'b11110;
                    endcase
                end

                default: glyph = 0;
            endcase
        end
    endfunction

    // ===================================
    // HUSS HUSS HUSS TEXT
    // ===================================

    reg text_pixel;
    reg [1:0] letter_id;
    reg [4:0] font_row;
    reg [2:0] text_col;

    always @(*) begin
        text_pixel = 0;
        letter_id = 0;
        text_col = 0;
        font_row = 0;

        if (y >= 16 && y < 23) begin

            // H
            if ((x >= 38 && x < 43) ||
                (x >= 68 && x < 73) ||
                (x >= 98 && x < 103)) begin
                letter_id = 0;

                if (x < 43)
                    text_col = x - 38;
                else if (x < 73)
                    text_col = x - 68;
                else
                    text_col = x - 98;

                text_pixel = 1;
            end

            // U
            else if ((x >= 44 && x < 49) ||
                     (x >= 74 && x < 79) ||
                     (x >= 104 && x < 109)) begin
                letter_id = 1;

                if (x < 49)
                    text_col = x - 44;
                else if (x < 79)
                    text_col = x - 74;
                else
                    text_col = x - 104;

                text_pixel = 1;
            end

            // S
            else if ((x >= 50 && x < 55) ||
                     (x >= 56 && x < 61) ||
                     (x >= 80 && x < 85) ||
                     (x >= 86 && x < 91) ||
                     (x >= 110 && x < 115) ||
                     (x >= 116 && x < 121)) begin
                letter_id = 2;

                if (x < 55)
                    text_col = x - 50;
                else if (x < 61)
                    text_col = x - 56;
                else if (x < 85)
                    text_col = x - 80;
                else if (x < 91)
                    text_col = x - 86;
                else if (x < 115)
                    text_col = x - 110;
                else
                    text_col = x - 116;

                text_pixel = 1;
            end

            font_row = glyph(letter_id, y - 16);

            if (text_pixel)
                text_pixel = font_row[4 - text_col];
        end
    end

    // ===================================
    // VGA RENDERING
    // ===================================

    always @(*) begin
        R = 0;
        G = 0;
        B = 0;

        if (video_active) begin

            // Dark blue background
            R = 0;
            G = 0;
            B = 1;

            // Grey countertop
            if (y >= 85) begin
                R = 1;
                G = 1;
                B = 1;
            end

            // Wrapping paper base
            if (rect(x,y,42,55,118,87)) begin
                R = 2;
                G = 2;
                B = 3;
            end

            // ===================================
            // BURGER
            // ===================================

            // Bottom bun
            if (rect(x,y,55,74,105,82)) begin
                R = 3;
                G = 2;
                B = 0;
            end

            // Patty
            if (rect(x,y,53,69,107,76)) begin
                R = 1;
                G = 0;
                B = 0;
            end

            // Cheese
            if (rect(x,y,52,66,108,71)) begin
                R = 3;
                G = 3;
                B = 0;
            end

            // Lettuce
            if (rect(x,y,51,63,109,67)) begin
                R = 0;
                G = 3;
                B = 0;
            end

            // Top bun
            if (rect(x,y,56,57,104,64) ||
                rect(x,y,62,53,98,59)) begin
                R = 3;
                G = 2;
                B = 0;
            end

            // Sesame seeds
            if (rect(x,y,67,56,70,57) ||
                rect(x,y,78,55,81,56) ||
                rect(x,y,91,57,94,58)) begin
                R = 3;
                G = 3;
                B = 3;
            end

            // ===================================
            // ANIMATED WRAPPING
            // ===================================

            // Left fold
            if (left_fold > 0 &&
                x >= 42 &&
                x < 42 + left_fold &&
                y >= 55 && y < 82) begin
                R = 3;
                G = 3;
                B = 3;
            end

            // Left crease
            if (left_fold > 0 &&
                x >= 41 + left_fold &&
                x < 42 + left_fold &&
                y >= 55 && y < 82) begin
                R = 1;
                G = 1;
                B = 2;
            end

            // Right fold
            if (right_fold > 0 &&
                x < 118 &&
                x >= 118 - right_fold &&
                y >= 55 && y < 82) begin
                R = 3;
                G = 3;
                B = 3;
            end

            // Right crease
            if (right_fold > 0 &&
                x >= 118 - right_fold &&
                x < 119 - right_fold &&
                y >= 55 && y < 82) begin
                R = 1;
                G = 1;
                B = 2;
            end

            // Bottom fold
            if (bottom_fold > 0 &&
                x >= 50 && x < 110 &&
                y >= 87 - bottom_fold &&
                y < 87) begin
                R = 2;
                G = 2;
                B = 3;
            end

            // Bottom crease
            if (bottom_fold > 0 &&
                x >= 50 && x < 110 &&
                y >= 87 - bottom_fold &&
                y < 88 - bottom_fold) begin
                R = 1;
                G = 1;
                B = 2;
            end

            // Top fold
            if (top_fold > 0 &&
                x >= 50 && x < 110 &&
                y >= 53 &&
                y < 53 + top_fold) begin
                R = 3;
                G = 3;
                B = 3;
            end

            // Top crease
            if (top_fold > 0 &&
                x >= 50 && x < 110 &&
                y >= 52 + top_fold &&
                y < 53 + top_fold) begin
                R = 1;
                G = 1;
                B = 2;
            end

            // Red wrapper seal
            if (frame >= 175 &&
                rect(x,y,72,67,88,73)) begin
                R = 3;
                G = 0;
                B = 0;
            end

            // Yellow seal centre
            if (frame >= 175 &&
                rect(x,y,78,69,82,71)) begin
                R = 3;
                G = 3;
                B = 0;
            end

            // HUSS HUSS HUSS text
            if (text_pixel) begin
                R = 3;
                G = 3;
                B = 0;
            end
        end
    end

endmodule

`default_nettype wire
