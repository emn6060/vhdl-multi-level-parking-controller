library ieee;
use ieee.std_logic_1164.all;

-- Sistem saatini bolerek her TIK_BOLEN saat darbesinde bir tik (zaman birimi) uretir.
entity tikUretici is
    generic (
        TIK_BOLEN : positive := 10000000
    );
    port (
        clk, rst : in  std_logic;
        tik      : out std_logic
    );
end entity tikUretici;

architecture davranis of tikUretici is
    signal sayac : integer range 0 to TIK_BOLEN - 1 := 0;
begin

    -- Sayac her TIK_BOLEN darbede sifirlanir ve o anda tik bir saat suresince 1 olur.
    process (clk)
    begin
        if rising_edge(clk) then
            tik <= '0';
            if rst = '1' then
                sayac <= 0;
            elsif sayac = TIK_BOLEN - 1 then
                sayac <= 0;
                tik   <= '1';
            else
                sayac <= sayac + 1;
            end if;
        end if;
    end process;

end architecture davranis;
