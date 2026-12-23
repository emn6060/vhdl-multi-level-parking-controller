library ieee;
use ieee.std_logic_1164.all;

-- Bir katin rampa sensor ciftinden aracin kata girdigini mi yoksa kattan ciktigini mi algilayan FSM.
entity katGecisFsm is
    generic (
        ZAMAN_ASIMI : positive := 300
    );
    port (
        clk, rst, tik                : in  std_logic;
        sensorA, sensorB             : in  std_logic;
        kataGiris, kattanCikis, hata : out std_logic
    );
end entity katGecisFsm;

architecture davranis of katGecisFsm is

    type KatDurumu is (BEKLE, GIRIS_A, GIRIS_AB, GIRIS_B,
                       CIKIS_B, CIKIS_BA, CIKIS_A, HATA_DURUMU);

    signal durum    : KatDurumu := BEKLE;
    signal sensorAB : std_logic_vector(1 downto 0);
    signal sure     : integer range 0 to ZAMAN_ASIMI := 0;

begin

    sensorAB <= sensorA & sensorB;

    -- A->AB->B sirasini kata giris, B->AB->A sirasini kattan cikis olarak sayar; arada takilan arac icin hata verir.
    process (clk)
        variable sonraki : KatDurumu;
    begin
        if rising_edge(clk) then
            kataGiris   <= '0';
            kattanCikis <= '0';
            if rst = '1' then
                durum <= BEKLE;
                sure  <= 0;
            else
                sonraki := durum;
                case durum is
                    when BEKLE =>
                        case sensorAB is
                            when "10"   => sonraki := GIRIS_A;
                            when "01"   => sonraki := CIKIS_B;
                            when "11"   => sonraki := HATA_DURUMU;
                            when others => null;
                        end case;

                    when GIRIS_A =>
                        case sensorAB is
                            when "11"   => sonraki := GIRIS_AB;
                            when "00"   => sonraki := BEKLE;
                            when "01"   => sonraki := HATA_DURUMU;
                            when others => null;
                        end case;

                    when GIRIS_AB =>
                        case sensorAB is
                            when "01"   => sonraki := GIRIS_B;
                            when "10"   => sonraki := GIRIS_A;
                            when "00"   => sonraki := HATA_DURUMU;
                            when others => null;
                        end case;

                    when GIRIS_B =>
                        case sensorAB is
                            when "00"   => sonraki := BEKLE;
                                           kataGiris <= '1';
                            when "11"   => sonraki := GIRIS_AB;
                            when "10"   => sonraki := HATA_DURUMU;
                            when others => null;
                        end case;

                    when CIKIS_B =>
                        case sensorAB is
                            when "11"   => sonraki := CIKIS_BA;
                            when "00"   => sonraki := BEKLE;
                            when "10"   => sonraki := HATA_DURUMU;
                            when others => null;
                        end case;

                    when CIKIS_BA =>
                        case sensorAB is
                            when "10"   => sonraki := CIKIS_A;
                            when "01"   => sonraki := CIKIS_B;
                            when "00"   => sonraki := HATA_DURUMU;
                            when others => null;
                        end case;

                    when CIKIS_A =>
                        case sensorAB is
                            when "00"   => sonraki := BEKLE;
                                           kattanCikis <= '1';
                            when "11"   => sonraki := CIKIS_BA;
                            when "01"   => sonraki := HATA_DURUMU;
                            when others => null;
                        end case;

                    when HATA_DURUMU =>
                        if sensorAB = "00" then sonraki := BEKLE; end if;
                end case;

                if sonraki /= durum then
                    sure <= 0;
                elsif durum /= BEKLE and sure >= ZAMAN_ASIMI then
                    sonraki := HATA_DURUMU;
                elsif tik = '1' and sure < ZAMAN_ASIMI then
                    sure <= sure + 1;
                end if;
                durum <= sonraki;
            end if;
        end if;
    end process;

    hata <= '1' when durum = HATA_DURUMU else '0';

end architecture davranis;
