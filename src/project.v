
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

    // ==========================================
    // VGA SIGNALS
    // ==========================================

    wire hsync;
    wire vsync;
    wire video_active;

    wire [9:0] pix_x;
    wire [9:0] pix_y;
    wire [7:0] x = pix_x[9:2];
    wire [6:0] y = pix_y[8:2];

    reg [1:0] R;
    reg [1:0] G;
    reg [1:0] B;

    // TinyVGA PMOD output mapping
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

    // ==========================================
    // ANIMATION TIMER
    // ==========================================

    // 180 frames = approximately 3 seconds
    // assuming a 60 Hz VGA refresh rate.

    reg [7:0] frame;
    reg vsync_d;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            frame   <= 0;
            vsync_d <= 1'b1;
        end else begin
            vsync_d <= vsync;

            // Detect falling edge of VSYNC
            if (vsync_d && !vsync) begin
                if (frame == 179)
                    frame <= 0;
                else
                    frame <= frame + 1'b1;
            end
        end
    end

    // ==========================================
    // WRAPPING ANIMATION
    // ==========================================

    reg [7:0] left_fold;
    reg [7:0] right_fold;
    reg [7:0] bottom_fold;
    reg [7:0] top_fold;

    always @(*) begin

        left_fold   = 0;
        right_fold  = 0;
        bottom_fold = 0;
        top_fold    = 0;

        // Stage 1: Left paper folds inward
        if (frame >= 20 && frame < 50)
            left_fold = (frame - 20) * 4;
        else if (frame >= 50)
            left_fold = 120;

        // Stage 2: Right paper folds inward
        if (frame >= 50 && frame < 80)
            right_fold = (frame - 50) * 4;
        else if (frame >= 80)
            right_fold = 120;

        // Stage 3: Bottom paper folds upward
        if (frame >= 80 && frame < 105)
            bottom_fold = (frame - 80) * 4;
        else if (frame >= 105)
            bottom_fold = 100;

        // Stage 4: Top paper folds downward
        if (frame >= 105 && frame < 130)
            top_fold = (frame - 105) * 4;
        else if (frame >= 130)
            top_fold = 100;

    end

    // ==========================================
    // RECTANGLE DRAWING FUNCTION
    // ==========================================

    function rect;
        input [9:0] x;
        input [9:0] y;
        input [9:0] x0;
        input [9:0] y0;
        input [9:0] x1;
        input [9:0] y1;

        begin
            rect = (x >= x0 && x < x1 &&
                    y >= y0 && y < y1);
        end
    endfunction

    // ==========================================
    // PIXEL FONT: H, U, S
    // ==========================================

    function [4:0] glyph;
        input [1:0] letter;
        input [2:0] row;

        begin
            glyph = 5'b00000;

            case (letter)

                // H
                2'd0: begin
                    case (row)
                        0,1,2,4,5,6:
                            glyph = 5'b10001;
                        3:
                            glyph = 5'b11111;
                    endcase
                end

                // U
                2'd1: begin
                    case (row)
                        0,1,2,3,4,5:
                            glyph = 5'b10001;
                        6:
                            glyph = 5'b01110;
                    endcase
                end

                // S
                2'd2: begin
                    case (row)
                        0:
                            glyph = 5'b01111;
                        1,2:
                            glyph = 5'b10000;
                        3:
                            glyph = 5'b01110;
                        4,5:
                            glyph = 5'b00001;
                        6:
                            glyph = 5'b11110;
                    endcase
                end

                default:
                    glyph = 5'b00000;

            endcase
        end
    endfunction

    // ==========================================
    // HUSS HUSS HUSS TEXT
    // ==========================================

    // 14 character cells, 6 pixels per cell,
    // scaled by 3 = 252 pixels wide.
    //
    // Starting x = (640 - 252) / 2 = 194.

    wire [9:0] tx = (pix_x - 10'd194) / 3;
    wire [9:0] ty = (pix_y - 10'd80) / 3;

    reg text_pixel;
    reg [1:0] letter_id;
    reg [4:0] font_row;
    reg [4:0] char_index;
    reg [3:0] char_col;

    always @(*) begin

        text_pixel = 0;
        letter_id  = 0;
        font_row   = 0;
        char_index = 0;
        char_col   = 0;

        if (pix_x >= 194 && pix_x < 446 &&
            pix_y >= 80 && pix_y < 101) begin

            char_index = tx / 6;
            char_col   = tx % 6;

            // HUSS HUSS HUSS
            case (char_index)
                0, 5, 10:
                    letter_id = 0; // H

                1, 6, 11:
                    letter_id = 1; // U

                2, 3, 7, 8, 12, 13:
                    letter_id = 2; // S

                default:
                    letter_id = 0;
            endcase

            // Blank spaces at positions 4 and 9
            if (char_index < 14 &&
                char_index != 4 &&
                char_index != 9 &&
                char_col < 5) begin

                font_row = glyph(letter_id, ty[2:0]);

                case (char_col)
                    0: text_pixel = font_row[4];
                    1: text_pixel = font_row[3];
                    2: text_pixel = font_row[2];
                    3: text_pixel = font_row[1];
                    4: text_pixel = font_row[0];
                    default: text_pixel = 0;
                endcase

            end
        end
    end

    // ==========================================
    // VGA GRAPHICS
    // ==========================================

    always @(*) begin

        R = 0;
        G = 0;
        B = 0;

        if (video_active) begin

            // ----------------------------------
            // BACKGROUND
            // ----------------------------------

            // Dark blue background
            R = 0;
            G = 0;
            B = 1;

            // Countertop
            if (pix_y >= 340) begin
                R = 1;
                G = 1;
                B = 1;
            end

            // ----------------------------------
            // WRAPPING PAPER BASE
            // ----------------------------------

            if (rect(
                pix_x, pix_y,
                170, 220, 470, 345
            )) begin
                R = 2;
                G = 2;
                B = 3;
            end

            // Paper border
            if (rect(
                pix_x, pix_y,
                170, 220, 470, 224
            )) begin
                R = 3;
                G = 3;
                B = 3;
            end

            // ----------------------------------
            // BURGER BOTTOM BUN
            // ----------------------------------

            if (rect(
                pix_x, pix_y,
                245, 290, 395, 315
            )) begin
                R = 3;
                G = 2;
                B = 0;
            end

            // ----------------------------------
            // BURGER PATTY
            // ----------------------------------

            if (rect(
                pix_x, pix_y,
                240, 277, 400, 295
            )) begin
                R = 1;
                G = 0;
                B = 0;
            end

            // ----------------------------------
            // CHEESE
            // ----------------------------------

            if (rect(
                pix_x, pix_y,
                238, 269, 402, 281
            )) begin
                R = 3;
                G = 3;
                B = 0;
            end

            // ----------------------------------
            // LETTUCE
            // ----------------------------------

            if (rect(
                pix_x, pix_y,
                235, 260, 405, 272
            )) begin
                R = 0;
                G = 3;
                B = 0;
            end

            // ----------------------------------
            // TOP BUN
            // ----------------------------------

            if (
                rect(pix_x,pix_y,250,239,390,262) ||
                rect(pix_x,pix_y,265,226,375,245)
            ) begin
                R = 3;
                G = 2;
                B = 0;
            end

            // Sesame seeds
            if (
                rect(pix_x,pix_y,280,234,288,238) ||
                rect(pix_x,pix_y,315,230,323,234) ||
                rect(pix_x,pix_y,350,236,358,240)
            ) begin
                R = 3;
                G = 3;
                B = 3;
            end

            // ==================================
            // ANIMATED PAPER FOLDS
            // ==================================

            // ----------------------------------
            // LEFT FOLD
            // ----------------------------------

            if (
                pix_x >= 170 &&
                pix_x < 170 + left_fold &&
                pix_y >= 225 &&
                pix_y < 320
            ) begin
                R = 3;
                G = 3;
                B = 3;
            end

            // Left fold crease
            if (
                left_fold > 0 &&
                pix_x >= 170 + left_fold - 3 &&
                pix_x < 170 + left_fold &&
                pix_y >= 225 &&
                pix_y < 320
            ) begin
                R = 1;
                G = 1;
                B = 2;
            end

            // ----------------------------------
            // RIGHT FOLD
            // ----------------------------------

            if (
                pix_x < 470 &&
                pix_x >= 470 - right_fold &&
                pix_y >= 225 &&
                pix_y < 320
            ) begin
                R = 3;
                G = 3;
                B = 3;
            end

            // Right fold crease
            if (
                right_fold > 0 &&
                pix_x >= 470 - right_fold &&
                pix_x < 473 - right_fold &&
                pix_y >= 225 &&
                pix_y < 320
            ) begin
                R = 1;
                G = 1;
                B = 2;
            end

            // ----------------------------------
            // BOTTOM FOLD
            // ----------------------------------

            if (
                pix_x >= 220 &&
                pix_x < 420 &&
                pix_y >= 345 - bottom_fold &&
                pix_y < 345
            ) begin
                R = 2;
                G = 2;
                B = 3;
            end

            // Bottom fold crease
            if (
                bottom_fold > 0 &&
                pix_x >= 220 &&
                pix_x < 420 &&
                pix_y >= 345 - bottom_fold &&
                pix_y < 348 - bottom_fold
            ) begin
                R = 1;
                G = 1;
                B = 2;
            end

            // ----------------------------------
            // TOP FOLD
            // ----------------------------------

            if (
                pix_x >= 220 &&
                pix_x < 420 &&
                pix_y >= 220 &&
                pix_y < 220 + top_fold
            ) begin
                R = 3;
                G = 3;
                B = 3;
            end

            // Top fold crease
            if (
                top_fold > 0 &&
                pix_x >= 220 &&
                pix_x < 420 &&
                pix_y >= 217 + top_fold &&
                pix_y < 220 + top_fold
            ) begin
                R = 1;
                G = 1;
                B = 2;
            end

            // ----------------------------------
            // RED WRAPPER SEAL
            // ----------------------------------

            if (
                frame >= 135 &&
                rect(
                    pix_x, pix_y,
                    285, 265, 355, 285
                )
            ) begin
                R = 3;
                G = 0;
                B = 0;
            end

            // Small yellow centre of seal
            if (
                frame >= 135 &&
                rect(
                    pix_x, pix_y,
                    310, 270, 330, 280
                )
            ) begin
                R = 3;
                G = 3;
                B = 0;
            end

            // ==================================
            // HUSS HUSS HUSS TEXT
            // ==================================

            // Yellow text remains visible
            // throughout the animation.

            if (text_pixel) begin
                R = 3;
                G = 3;
                B = 0;
            end

        end
    end

endmodule

`default_nettype wire
