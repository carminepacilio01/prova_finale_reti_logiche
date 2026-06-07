-- Prova finale progetto di reti logiche
-- Studente: Carmine Pacilio - 10696566

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity project_reti_logiche is
    port(
        i_clk   : in std_logic;
        i_rst   : in std_logic;
        i_start : in std_logic;
        i_add   : in std_logic_vector(15 downto 0);
        i_k     : in std_logic_vector(9 downto 0);
        
        o_done  : out std_logic;
        
        o_mem_addr : out std_logic_vector(15 downto 0);
        i_mem_data : in std_logic_vector(7 downto 0);
        o_mem_data : out std_logic_vector(7  downto 0);
        o_mem_we   : out std_logic;
        o_mem_en   : out std_logic
    );
    
end project_reti_logiche;

architecture behavioral of project_reti_logiche is
    type state_type is (RESET, IDLE, ASK_WORD, READ_WORD, COMPUTE, WRITE_W, WRITE_C, DONE);

    -- signals for the FSM
    signal next_state, current_state: state_type;
    
    -- signals for internal register
    signal k_reg, k_new       : std_logic_vector(9 downto 0);
    signal lwrd_reg, lwrd_new : std_logic_vector(7 downto 0);
    signal cred_reg, cred_new : integer range 0 to 31;
    signal add_reg, add_new   : std_logic_vector(15 downto 0);

    -- signals for ouput update
    signal add_next : std_logic_vector(15 downto 0);
    signal data_out : std_logic_vector(7  downto 0);
    signal we_out   : std_logic;
    signal en_out   : std_logic;
    signal done_out : std_logic;
    
begin
    state_reg: process(i_clk, i_rst)
    begin
        if i_rst = '1' then
            -- reset the outputs
            o_done   <= '0';

            o_mem_we   <= '0';
            o_mem_en   <= '0';
            o_mem_addr <= (others => '0');
            o_mem_data <= (others => '0');

            -- reset internal registers
            add_reg  <= (others => '0');
            k_reg    <= (others => '0');
            lwrd_reg <= (others => '0');
            cred_reg <= 0;

            -- set the FSM to the reset state
            current_state <= RESET;
        elsif rising_edge(i_clk) then
             -- update output values
             o_done     <= done_out;
             o_mem_we   <= we_out;
             o_mem_en   <= en_out;
             o_mem_addr <= add_next;
             o_mem_data <= data_out;
 
             -- update registers
             add_reg <= add_new;
             k_reg <= k_new;
             lwrd_reg <= lwrd_new;
             cred_reg <= cred_new;

            current_state <= next_state;
        end if;
    end process;
    
    lambda_delta: process(current_state, i_rst, i_start, i_k, i_add, add_reg, i_mem_data, k_reg, lwrd_reg, cred_reg)
        -- Temporary variable for unsigned arithmetic.
        variable temp_address : unsigned(15 downto 0); 
        variable temp_k       : unsigned(9 downto 0);  
    begin
        -- Default internal signals to prevent inferring latches.
        we_out   <= '0';
        en_out   <= '0';
        done_out <= '0';
        add_next <= add_reg;
        data_out <= (others => '0');
        add_new  <= add_reg;
        k_new    <= k_reg;
        lwrd_new <= lwrd_reg;
        cred_new <= cred_reg;

        case current_state is
            -- RESET: remains in this state until i_reset is set back to 0.
            when RESET =>
                if i_rst = '0' then
                    next_state <= IDLE;
                else
                    next_state <= RESET;
                end if;
            --  IDLE: the machine is ready, it is waiting for a start signal, when a start signal is 
            --        received, it stores the starting address and the sequence len in two registers.
            when IDLE =>
                if i_start = '1' then
                    we_out   <= '0';
                    en_out   <= '0';
                    
                    k_new   <= i_k;
                    add_new <= i_add;

                    if unsigned(i_k) = 0 then
                        done_out <= '1';
                        next_state <= DONE;
                    else 
                        next_state <= ASK_WORD;
                    end if;
                else
                    next_state <= IDLE;
                end if;
            -- ASK_WORD: In this state the machine writes the address of the next word to read on RAM.
            when ASK_WORD =>
                en_out   <= '1';
                we_out   <= '0';

                add_next <= add_reg;

                next_state <= READ_WORD;
            --  READ_WORD: on the next cloakc cycle the word will be available on i_mem_data.
            when READ_WORD =>
                we_out   <= '0';
                en_out   <= '0';    
                next_state <= COMPUTE;
            --  COMPUTE: calculating credibility score.
            when COMPUTE =>
                if unsigned(i_mem_data) = 0 then
                    if cred_reg > 0 then
                        cred_new <= cred_reg - 1;
                    else
                        cred_new <= 0;
                    end if;
                    data_out <= lwrd_reg;
                else
                    cred_new <= 31; 
                    lwrd_new <= i_mem_data;
                    data_out <= i_mem_data;
                end if;

                we_out   <= '1';
                en_out   <= '1';
                add_next <= add_reg;

                next_state <= WRITE_W;
            --  WRITE_W: write the word on the memory, this can be the current value if /= 0 or
            --           the last valid value.
            when WRITE_W =>
                temp_address := unsigned(add_reg) + 1;
                add_new  <= std_logic_vector(temp_address);

                we_out   <= '1';
                en_out   <= '1';
                add_next <= std_logic_vector(temp_address);

                data_out <= std_logic_vector(to_unsigned(cred_reg, 8));

                next_state <= WRITE_C;
            --  WRITE_C: write the credibility on the memory, this can be 31 if current word /= 0 or
            --           a value in [31; 0] otherwise.
            when WRITE_C =>
                temp_k := unsigned(k_reg) - 1;
                k_new   <= std_logic_vector(temp_k);

                temp_address := unsigned(add_reg) + 1;
                add_new  <= std_logic_vector(temp_address);
                
                we_out   <= '0';
                en_out   <= '0';
                
                if temp_k = 0 then 
                    next_state <= DONE;
                else 
                    next_state <= ASK_WORD;
                end if;
            --  DONE: waits the start signal to be set at 0 and then prepares the machine for a new run.
            when DONE =>
                if i_start = '0' then
                    done_out   <= '0';

                    add_next <= (others => '0');
                    data_out <= (others => '0');

                    add_new  <= (others => '0');
                    k_new    <= (others => '0');
                    lwrd_new <= (others => '0');
                    cred_new <= 0;

                    next_state <= IDLE;
                else 
                    done_out <= '1';
                    next_state <= DONE;
                end if;
       end case;
    end process;
end behavioral;