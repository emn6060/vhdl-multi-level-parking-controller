library ieee;
use ieee.std_logic_1164.all;

-- Tasarimi generic ile verilen kat sayisi, kapasite ve surelerle doldurup her araci beklenen degerlerle karsilastiran testbench.
entity otoparkParametrikTb is
    generic (
        KAT_SAYISI     : positive := 4;
        KAT_KAPASITESI : positive := 2;
        KAPANMA_SURESI : positive := 5;
        ZAMAN_ASIMI    : positive := 40
    );
end otoparkParametrikTb;

architecture test of otoparkParametrikTb is

    component otoparkKontrol is
        generic (KAT_SAYISI, KAT_KAPASITESI, TIK_BOLEN, KAPANMA_SURESI, ZAMAN_ASIMI : positive);
        port (
            clk, rst                   : in  std_logic;
            girisA, girisB             : in  std_logic;
            cikisA, cikisB             : in  std_logic;
            katA, katB                 : in  std_logic_vector(KAT_SAYISI - 1 downto 0);
            acil, alarmSil             : in  std_logic;
            izlenenKat                 : in  integer range 0 to KAT_SAYISI - 1;
            girisBariyer, cikisBariyer : out std_logic;
            kirmiziIsik, atamaGecerli  : out std_logic;
            atananKat                  : out integer range 0 to KAT_SAYISI - 1;
            toplamArac                 : out integer range 0 to KAT_SAYISI * KAT_KAPASITESI;
            izlenenKatArac             : out integer range 0 to KAT_KAPASITESI;
            dolulukYuzdesi             : out integer range 0 to 100;
            dolulukSeviyesi            : out std_logic_vector(1 downto 0);
            doluLed, alarm             : out std_logic;
            alarmKodu                  : out std_logic_vector(3 downto 0)
        );
    end component;

    constant TOPLAM_KAPASITE : positive := KAT_SAYISI * KAT_KAPASITESI;

    -- A'dan B'ye gecis sirasindaki AB degerleri.
    type SensorSirasi is array (1 to 4) of std_logic_vector(1 downto 0);
    constant ILERI : SensorSirasi := ("10", "11", "01", "00");

    signal clk                        : std_logic := '0';
    signal rst                        : std_logic := '1';
    signal giris, cikis               : std_logic_vector(1 downto 0) := "00";
    signal katA, katB                 : std_logic_vector(KAT_SAYISI - 1 downto 0) := (others => '0');
    signal acil, alarmSil             : std_logic := '0';
    signal izlenenKat                 : integer range 0 to KAT_SAYISI - 1 := 0;
    signal girisBariyer, cikisBariyer : std_logic;
    signal kirmiziIsik, atamaGecerli  : std_logic;
    signal atananKat                  : integer range 0 to KAT_SAYISI - 1;
    signal toplamArac                 : integer range 0 to KAT_SAYISI * KAT_KAPASITESI;
    signal izlenenKatArac             : integer range 0 to KAT_KAPASITESI;
    signal dolulukYuzdesi             : integer range 0 to 100;
    signal dolulukSeviyesi            : std_logic_vector(1 downto 0);
    signal doluLed, alarm             : std_logic;
    signal alarmKodu                  : std_logic_vector(3 downto 0);
    signal simBitti                   : boolean := false;

    -- Kosul dogruysa GECTI, yanlissa HATA yazar; hata varsa 1, yoksa 0 dondurur.
    function kontrol(kosul : boolean; mesaj : string) return integer is
    begin
        if kosul then
            report "[GECTI] " & mesaj;
            return 0;
        else
            report "[HATA] " & mesaj;
            return 1;
        end if;
    end kontrol;

begin

    dut : otoparkKontrol
        generic map (KAT_SAYISI => KAT_SAYISI, KAT_KAPASITESI => KAT_KAPASITESI, TIK_BOLEN => 4,
                     KAPANMA_SURESI => KAPANMA_SURESI, ZAMAN_ASIMI => ZAMAN_ASIMI)
        port map (
            clk => clk, rst => rst,
            girisA => giris(1), girisB => giris(0), cikisA => cikis(1), cikisB => cikis(0),
            katA => katA, katB => katB, acil => acil, alarmSil => alarmSil, izlenenKat => izlenenKat,
            girisBariyer => girisBariyer, cikisBariyer => cikisBariyer,
            kirmiziIsik => kirmiziIsik, atamaGecerli => atamaGecerli, atananKat => atananKat,
            toplamArac => toplamArac, izlenenKatArac => izlenenKatArac,
            dolulukYuzdesi => dolulukYuzdesi, dolulukSeviyesi => dolulukSeviyesi,
            doluLed => doluLed, alarm => alarm, alarmKodu => alarmKodu
        );

    clk <= not clk after 5 ns when not simBitti else '0';

    -- Otoparki tamamen doldurur; her aracta kat secimini, toplami, yuzdeyi ve seviyeyi kontrol eder.
    uyaran : process
        variable hatali : integer := 0;
        variable kat    : integer;
        variable seviye : std_logic_vector(1 downto 0);
    begin
        report "========== PARAMETRIK TEST: " & integer'image(KAT_SAYISI) & " kat x " & integer'image(KAT_KAPASITESI) & " arac ==========";
        wait for 50 ns;
        rst <= '0'; wait for 50 ns;

        for i in 1 to TOPLAM_KAPASITE loop
            for j in 1 to 4 loop giris <= ILERI(j); wait for 100 ns; end loop;
            kat := atananKat;
            for j in 1 to 4 loop katA(kat) <= ILERI(j)(1); katB(kat) <= ILERI(j)(0); wait for 100 ns; end loop;

            if i = TOPLAM_KAPASITE then
                seviye := "11";
            elsif i * 100 >= 80 * TOPLAM_KAPASITE then
                seviye := "10";
            elsif i * 100 >= 50 * TOPLAM_KAPASITE then
                seviye := "01";
            else
                seviye := "00";
            end if;
            hatali := hatali + kontrol(kat = (i - 1) mod KAT_SAYISI, "arac " & integer'image(i) & " -> kat " & integer'image(kat));
            hatali := hatali + kontrol(toplamArac = i and dolulukYuzdesi = (i * 100) / TOPLAM_KAPASITE and dolulukSeviyesi = seviye,
                                       "toplam " & integer'image(toplamArac) & ", doluluk %" & integer'image(dolulukYuzdesi));
        end loop;

        for k in 0 to KAT_SAYISI - 1 loop
            izlenenKat <= k; wait for 10 ns;
            hatali := hatali + kontrol(izlenenKatArac = KAT_KAPASITESI, "kat " & integer'image(k) & " dolu");
        end loop;
        giris <= "10"; wait for 100 ns;
        hatali := hatali + kontrol(doluLed = '1' and kirmiziIsik = '1' and alarm = '0', "dolu otoparkta yeni talep reddedildi, alarm yok");

        report "SONUC: " & integer'image(hatali) & " kontrol HATALI";
        simBitti <= true;
        wait;
    end process;

end test;
