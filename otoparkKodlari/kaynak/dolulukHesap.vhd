library ieee;
use ieee.std_logic_1164.all;

-- Toplam arac sayisindan doluluk yuzdesini, 4 seviyeli doluluk kodunu ve dolu bilgisini uretir.
entity dolulukHesap is
    generic (
        TOPLAM_KAPASITE : positive := 30
    );
    port (
        toplamArac      : in  integer range 0 to TOPLAM_KAPASITE;
        dolulukYuzdesi  : out integer range 0 to 100;
        dolulukSeviyesi : out std_logic_vector(1 downto 0);
        dolu            : out std_logic
    );
end entity dolulukHesap;

architecture davranis of dolulukHesap is
    signal yuzde : integer range 0 to 100;
begin

    yuzde          <= (toplamArac * 100) / TOPLAM_KAPASITE;
    dolulukYuzdesi <= yuzde;
    dolu           <= '1' when toplamArac = TOPLAM_KAPASITE else '0';

    dolulukSeviyesi <= "11" when yuzde = 100 else
                       "10" when yuzde >= 80 else
                       "01" when yuzde >= 50 else
                       "00";

end architecture davranis;
