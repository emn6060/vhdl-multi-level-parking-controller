library ieee;
use ieee.std_logic_1164.all;

-- Hata kaynaklarini alarm koduna kilitler; alarmSil ile yalnizca artik devam etmeyen hatalar silinir.
entity alarmBirimi is
    port (
        clk, rst, alarmSil   : in  std_logic;
        girisHata, cikisHata : in  std_logic;
        katHata, sayimHatasi : in  std_logic;
        alarm                : out std_logic;
        alarmKodu            : out std_logic_vector(3 downto 0)
    );
end entity alarmBirimi;

architecture davranis of alarmBirimi is
    signal kod      : std_logic_vector(3 downto 0) := "0000";
    signal yeniHata : std_logic_vector(3 downto 0);
begin

    yeniHata <= sayimHatasi & katHata & cikisHata & girisHata;

    -- Gelen hata bitlerini saklar; silme isteginde kodu o anki hatalarla yeniden yukler.
    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                kod <= "0000";
            elsif alarmSil = '1' then
                kod <= yeniHata;
            else
                kod <= kod or yeniHata;
            end if;
        end if;
    end process;

    alarmKodu <= kod;
    alarm     <= '0' when kod = "0000" else '1';

end architecture davranis;
