library ieee;
use ieee.std_logic_1164.all;

-- Giris kapisini yoneten FSM: talebi kabul/ret eder, kat atar, bariyeri acar ve tamamlanan girisi bildirir.
entity girisFsm is
    generic (
        KAT_SAYISI     : positive := 3;
        KAPANMA_SURESI : positive := 30;
        ZAMAN_ASIMI    : positive := 300
    );
    port (
        clk, rst, tik        : in  std_logic;
        sensorA, sensorB     : in  std_logic;
        acil, dolu           : in  std_logic;
        enBosKat             : in  integer range 0 to KAT_SAYISI - 1;
        bariyer, kirmiziIsik : out std_logic;
        atananKat            : out integer range 0 to KAT_SAYISI - 1;
        atamaGecerli         : out std_logic;
        gecisTamam, hata     : out std_logic
    );
end entity girisFsm;

architecture davranis of girisFsm is

    type GirisDurumu is (BEKLE, REDDET, BARIYER_ACIK, GECIS_ORTADA, GECIS_SONU,
                         KAPANMA_BEKLE, HATA_ACIK, HATA_KAPALI);

    constant SURE_SINIRI : positive := KAPANMA_SURESI + ZAMAN_ASIMI;

    signal durum     : GirisDurumu := BEKLE;
    signal sensorAB  : std_logic_vector(1 downto 0);
    signal oncekiAB  : std_logic_vector(1 downto 0) := "00";
    signal sure      : integer range 0 to SURE_SINIRI := 0;
    signal bariyerIc : std_logic;
    signal ret       : std_logic;

begin

    sensorAB <= sensorA & sensorB;
    ret      <= dolu and sensorA;

    -- Sonraki durumu sensorlere gore secer, sonra acil durumu, sureleri ve kat atamasini uygular.
    process (clk)
        variable sonraki : GirisDurumu;
    begin
        if rising_edge(clk) then
            gecisTamam <= '0';
            oncekiAB   <= sensorAB;

            if rst = '1' then
                sure      <= 0;
                atananKat <= 0;
                if acil = '1' or bariyerIc = '1' then
                    durum <= KAPANMA_BEKLE;
                else
                    durum <= BEKLE;
                end if;
            else
                sonraki := durum;
                case durum is
                    when BEKLE =>
                        case sensorAB is
                            when "00"   => null;
                            when "10"   => if dolu = '1' then sonraki := REDDET; else sonraki := BARIYER_ACIK; end if;
                            when others => sonraki := HATA_KAPALI;
                        end case;

                    when REDDET =>
                        case sensorAB is
                            when "00"   => sonraki := BEKLE;
                            when "10"   => if dolu = '0' then sonraki := BARIYER_ACIK; end if;
                            when others => sonraki := HATA_KAPALI;
                        end case;

                    when BARIYER_ACIK =>
                        case sensorAB is
                            when "11"   => sonraki := GECIS_ORTADA;
                            when "00"   => sonraki := KAPANMA_BEKLE;
                            when "01"   => sonraki := HATA_ACIK;
                            when others => null;
                        end case;

                    when GECIS_ORTADA =>
                        case sensorAB is
                            when "01"   => sonraki := GECIS_SONU;
                            when "10"   => sonraki := BARIYER_ACIK;
                            when "00"   => sonraki := HATA_ACIK;
                            when others => null;
                        end case;

                    when GECIS_SONU =>
                        case sensorAB is
                            when "00"   => sonraki := KAPANMA_BEKLE;
                                           gecisTamam <= '1';
                            when "11"   => sonraki := GECIS_ORTADA;
                            when "10"   => sonraki := HATA_ACIK;
                            when others => null;
                        end case;

                    when KAPANMA_BEKLE =>
                        if sensorAB = "11" or (sensorAB = "10" and oncekiAB = "01") then
                            sonraki := HATA_ACIK;
                        elsif sensorAB = "10" and oncekiAB = "10" and dolu = '0' then
                            sonraki := BARIYER_ACIK;
                        end if;

                    when HATA_ACIK =>
                        if sensorAB = "00" then sonraki := KAPANMA_BEKLE; end if;

                    when HATA_KAPALI =>
                        if sensorAB = "00" then sonraki := BEKLE; end if;
                end case;

                -- Acilde bariyeri kapatan durumlara gecilmez.
                if acil = '1' and (sonraki = BEKLE or sonraki = REDDET or sonraki = HATA_KAPALI) then
                    sonraki := KAPANMA_BEKLE;
                end if;

                -- Durum ve sensorler degismedigi surece sayar; acilde ve kirmizi isikta sure islemez.
                if sonraki /= durum or sensorAB /= oncekiAB or acil = '1' or ret = '1' then
                    sure <= 0;
                elsif durum = KAPANMA_BEKLE and sensorAB = "00" and sure >= KAPANMA_SURESI then
                    sonraki := BEKLE;
                elsif bariyerIc = '1' and sensorAB /= "00" and sure >= ZAMAN_ASIMI then
                    sonraki := HATA_ACIK;
                elsif tik = '1' and sure < SURE_SINIRI then
                    sure <= sure + 1;
                end if;

                -- Talep kabul edilince o anki en bos kat atanir.
                if sonraki = BARIYER_ACIK and durum /= BARIYER_ACIK then
                    atananKat <= enBosKat;
                end if;
                durum <= sonraki;
            end if;
        end if;
    end process;

    bariyerIc    <= '0' when durum = BEKLE or durum = REDDET or durum = HATA_KAPALI else '1';
    bariyer      <= bariyerIc;
    kirmiziIsik  <= ret;
    atamaGecerli <= '1' when durum = BARIYER_ACIK or durum = GECIS_ORTADA or durum = GECIS_SONU else '0';
    hata         <= '1' when durum = HATA_ACIK or durum = HATA_KAPALI else '0';

end architecture davranis;
