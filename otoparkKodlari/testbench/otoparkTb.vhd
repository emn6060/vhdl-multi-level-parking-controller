library ieee;
use ieee.std_logic_1164.all;

-- Otopark sistemini 19 senaryoda sinayan, sonuclari kendisi kontrol eden testbench (SENARYO_NO = 0 ise hepsi).
entity otoparkTb is
    generic (SENARYO_NO : integer := 0);
end otoparkTb;

architecture test of otoparkTb is

    constant KAT_SAYISI     : positive := 3;
    constant KAT_KAPASITESI : positive := 10;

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

    type KatBeklenen is array (0 to KAT_SAYISI - 1) of integer;

    -- Gecis sirasindaki AB degerleri: ILERI = A'dan B'ye, GERI = B'den A'ya.
    type SensorSirasi is array (1 to 4) of std_logic_vector(1 downto 0);
    constant ILERI : SensorSirasi := ("10", "11", "01", "00");
    constant GERI  : SensorSirasi := ("01", "11", "10", "00");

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
    signal senaryo                    : integer := 0;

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
                     KAPANMA_SURESI => 5, ZAMAN_ASIMI => 40)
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

    -- Her senaryoya reset ile baslar, hareketleri uygular ve sonucu kontrol fonksiyonuyla denetler.
    uyaran : process
        variable hatali   : integer := 0;
        variable kat      : integer;
        variable beklenen : KatBeklenen;
    begin
        for s in 1 to 19 loop
            if SENARYO_NO = 0 or SENARYO_NO = s then
                senaryo <= s;
                rst <= '1'; wait for 50 ns;
                rst <= '0'; wait for 50 ns;
                case s is
                    when 1 =>
                        report "========== S1 : Reset ve baslangic durumu ==========";
                        hatali := hatali + kontrol(girisBariyer = '0' and cikisBariyer = '0' and alarm = '0',
                                                   "S1: bariyerler kapali, alarm yok");
                        hatali := hatali + kontrol(toplamArac = 0 and dolulukSeviyesi = "00", "S1: toplam 0, seviye 0");
                        beklenen := (0, 0, 0);
                        for k in 0 to KAT_SAYISI - 1 loop
                            izlenenKat <= k; wait for 10 ns;
                            hatali := hatali + kontrol(izlenenKatArac = beklenen(k),
                                                       "S1: kat " & integer'image(k) & " arac sayisi " & integer'image(beklenen(k)));
                        end loop;

                    when 2 =>
                        report "========== S2 : Normal giris, kata cikis, kattan inis ve cikis ==========";
                        giris <= "10"; wait for 100 ns;
                        hatali := hatali + kontrol(girisBariyer = '1' and atamaGecerli = '1' and atananKat = 0,
                                                   "S2: talep kabul edildi, bariyer acildi, kat 0 atandi");
                        giris <= "11"; wait for 100 ns;
                        giris <= "01"; wait for 100 ns;
                        hatali := hatali + kontrol(toplamArac = 0, "S2: gecis bitmeden arac sayilmadi");
                        giris <= "00"; wait for 100 ns;
                        hatali := hatali + kontrol(toplamArac = 1 and girisBariyer = '1',
                                                   "S2: tamamlanan gecis sayildi, bariyer henuz acik");
                        wait for 200 ns;
                        hatali := hatali + kontrol(girisBariyer = '0', "S2: kapanma suresi sonunda bariyer kapandi");
                        for j in 1 to 4 loop katA(0) <= ILERI(j)(1); katB(0) <= ILERI(j)(0); wait for 100 ns; end loop;
                        beklenen := (1, 0, 0);
                        for k in 0 to KAT_SAYISI - 1 loop
                            izlenenKat <= k; wait for 10 ns;
                            hatali := hatali + kontrol(izlenenKatArac = beklenen(k),
                                                       "S2: kat " & integer'image(k) & " arac sayisi " & integer'image(beklenen(k)));
                        end loop;
                        hatali := hatali + kontrol(dolulukYuzdesi = 3, "S2: doluluk %3");
                        for j in 1 to 4 loop katA(0) <= GERI(j)(1); katB(0) <= GERI(j)(0); wait for 100 ns; end loop;
                        beklenen := (0, 0, 0);
                        for k in 0 to KAT_SAYISI - 1 loop
                            izlenenKat <= k; wait for 10 ns;
                            hatali := hatali + kontrol(izlenenKatArac = beklenen(k),
                                                       "S2: kat " & integer'image(k) & " arac sayisi " & integer'image(beklenen(k)));
                        end loop;
                        hatali := hatali + kontrol(toplamArac = 1, "S2: katindan inen arac otoparktan cikana kadar toplamda");
                        for j in 1 to 4 loop cikis <= ILERI(j); wait for 100 ns; end loop;
                        hatali := hatali + kontrol(toplamArac = 0 and cikisBariyer = '1', "S2: cikis sayildi");
                        wait for 200 ns;
                        hatali := hatali + kontrol(cikisBariyer = '0' and alarm = '0', "S2: cikis bariyeri kapandi, alarm yok");

                    when 3 =>
                        report "========== S3 : Yarim kalan gecisler sayilmaz ==========";
                        giris <= "10"; wait for 100 ns;
                        giris <= "11"; wait for 100 ns;
                        giris <= "10"; wait for 100 ns;
                        giris <= "00"; wait for 300 ns;
                        hatali := hatali + kontrol(toplamArac = 0 and girisBariyer = '0',
                                                   "S3: kapidan geri donen arac sayilmadi, bariyer kapandi");
                        katA(1) <= '1'; wait for 100 ns; katB(1) <= '1'; wait for 100 ns;
                        katB(1) <= '0'; wait for 100 ns; katA(1) <= '0'; wait for 100 ns;
                        beklenen := (0, 0, 0);
                        for k in 0 to KAT_SAYISI - 1 loop
                            izlenenKat <= k; wait for 10 ns;
                            hatali := hatali + kontrol(izlenenKatArac = beklenen(k),
                                                       "S3: kat " & integer'image(k) & " arac sayisi " & integer'image(beklenen(k)));
                        end loop;
                        hatali := hatali + kontrol(alarm = '0', "S3: geri donus hata degil");

                    when 4 =>
                        report "========== S4 : En bos kata atama ==========";
                        for i in 1 to 4 loop
                            for j in 1 to 4 loop giris <= ILERI(j); wait for 100 ns; end loop;
                            kat := atananKat;
                            for j in 1 to 4 loop katA(kat) <= ILERI(j)(1); katB(kat) <= ILERI(j)(0); wait for 100 ns; end loop;
                            hatali := hatali + kontrol(kat = (i - 1) mod 3,
                                                       "S4: " & integer'image(i) & ". arac kat " & integer'image(kat));
                        end loop;
                        for j in 1 to 4 loop katA(1) <= GERI(j)(1); katB(1) <= GERI(j)(0); wait for 100 ns; end loop;
                        for j in 1 to 4 loop cikis <= ILERI(j); wait for 100 ns; end loop;
                        beklenen := (2, 0, 1);
                        for k in 0 to KAT_SAYISI - 1 loop
                            izlenenKat <= k; wait for 10 ns;
                            hatali := hatali + kontrol(izlenenKatArac = beklenen(k),
                                                       "S4: kat " & integer'image(k) & " arac sayisi " & integer'image(beklenen(k)));
                        end loop;
                        for j in 1 to 4 loop giris <= ILERI(j); wait for 100 ns; end loop;
                        hatali := hatali + kontrol(atananKat = 1 and toplamArac = 4, "S4: bosalan kat 1 atandi");

                    when 5 =>
                        report "========== S5 : Bariyer altinda arac varken bariyer kapanmaz ==========";
                        giris <= "10"; wait for 100 ns;
                        giris <= "11"; wait for 1000 ns;
                        hatali := hatali + kontrol(girisBariyer = '1', "S5: arac bariyer altinda beklerken bariyer acik");
                        giris <= "01"; wait for 100 ns;
                        giris <= "00"; wait for 100 ns;
                        giris <= "01"; wait for 500 ns;
                        hatali := hatali + kontrol(girisBariyer = '1' and alarm = '0',
                                                   "S5: kapanma beklerken B doldu, bariyer kapanmadi");
                        giris <= "00"; wait for 150 ns;
                        hatali := hatali + kontrol(girisBariyer = '1', "S5: sure bastan sayiliyor");
                        wait for 150 ns;
                        hatali := hatali + kontrol(girisBariyer = '0' and toplamArac = 1,
                                                   "S5: alan bosalinca bariyer kapandi, arac bir kez sayildi");

                    when 6 =>
                        report "========== S6 : Doluluk seviyeleri ve dolu iken ret ==========";
                        for i in 1 to 29 loop
                            for j in 1 to 4 loop giris <= ILERI(j); wait for 100 ns; end loop;
                            kat := atananKat;
                            for j in 1 to 4 loop katA(kat) <= ILERI(j)(1); katB(kat) <= ILERI(j)(0); wait for 100 ns; end loop;
                            case i is
                                when 14     => hatali := hatali + kontrol(dolulukYuzdesi = 46 and dolulukSeviyesi = "00", "S6: 14 arac, %46, seviye 0");
                                when 15     => hatali := hatali + kontrol(dolulukYuzdesi = 50 and dolulukSeviyesi = "01", "S6: 15 arac, %50, seviye 1");
                                when 23     => hatali := hatali + kontrol(dolulukYuzdesi = 76 and dolulukSeviyesi = "01", "S6: 23 arac, %76, seviye 1");
                                when 24     => hatali := hatali + kontrol(dolulukYuzdesi = 80 and dolulukSeviyesi = "10", "S6: 24 arac, %80, seviye 2");
                                when 29     => hatali := hatali + kontrol(dolulukYuzdesi = 96 and dolulukSeviyesi = "10", "S6: 29 arac, %96, seviye 2");
                                when others => null;
                            end case;
                        end loop;
                        giris <= "10"; wait for 100 ns;
                        giris <= "11"; wait for 100 ns;
                        giris <= "01"; wait for 100 ns;
                        giris <= "00"; wait for 10 ns;
                        giris <= "10"; wait for 100 ns;
                        hatali := hatali + kontrol(kirmiziIsik = '1' and atamaGecerli = '0' and girisBariyer = '1',
                                                   "S6: hemen arkadan gelen 31. arac reddedildi, bariyer uzerine kapanmadi");
                        giris <= "00"; wait for 300 ns;
                        hatali := hatali + kontrol(toplamArac = 30 and girisBariyer = '0' and kirmiziIsik = '0',
                                                   "S6: 31. arac sayilmadi, ayrilinca bariyer kapandi");
                        for j in 1 to 4 loop katA(2) <= ILERI(j)(1); katB(2) <= ILERI(j)(0); wait for 100 ns; end loop;
                        beklenen := (10, 10, 10);
                        for k in 0 to KAT_SAYISI - 1 loop
                            izlenenKat <= k; wait for 10 ns;
                            hatali := hatali + kontrol(izlenenKatArac = beklenen(k),
                                                       "S6: kat " & integer'image(k) & " arac sayisi " & integer'image(beklenen(k)));
                        end loop;
                        hatali := hatali + kontrol(dolulukYuzdesi = 100 and dolulukSeviyesi = "11" and doluLed = '1',
                                                   "S6: %100, seviye 3, dolu LED yandi");
                        giris <= "10"; wait for 2000 ns;
                        hatali := hatali + kontrol(kirmiziIsik = '1' and girisBariyer = '0' and alarm = '0',
                                                   "S6: kirmizi isikta bekleyen arac icin bariyer acilmadi, alarm yok");
                        giris <= "11"; wait for 100 ns;
                        hatali := hatali + kontrol(alarmKodu = "0001" and girisBariyer = '0',
                                                   "S6: kapali bariyerde B doldu, giris alarmi");
                        giris <= "00"; wait for 100 ns;
                        hatali := hatali + kontrol(toplamArac = 30, "S6: reddedilen arac sayilmadi");

                    when 7 =>
                        report "========== S7 : Kapilarda hatali sensor sirasi ==========";
                        giris <= "01"; wait for 100 ns;
                        hatali := hatali + kontrol(alarmKodu = "0001" and girisBariyer = '0',
                                                   "S7: giriste once B doldu, alarm 0001, bariyer kapali");
                        giris <= "00"; wait for 100 ns;
                        alarmSil <= '1'; wait for 10 ns; alarmSil <= '0'; wait for 20 ns;
                        hatali := hatali + kontrol(alarm = '0', "S7: hata bitince alarm silindi");
                        cikis <= "01"; wait for 100 ns;
                        hatali := hatali + kontrol(alarmKodu = "0010" and cikisBariyer = '0',
                                                   "S7: cikista once B doldu, alarm 0010, bariyer kapali");
                        cikis <= "00"; wait for 100 ns;
                        alarmSil <= '1'; wait for 10 ns; alarmSil <= '0'; wait for 20 ns;
                        giris <= "10"; wait for 100 ns;
                        giris <= "01"; wait for 100 ns;
                        hatali := hatali + kontrol(alarmKodu = "0001" and girisBariyer = '1',
                                                   "S7: 10 -> 01 atlamasi alarm verdi, bariyer acik");
                        giris <= "00"; wait for 300 ns;
                        alarmSil <= '1'; wait for 10 ns; alarmSil <= '0'; wait for 20 ns;
                        giris <= "10"; wait for 100 ns;
                        giris <= "11"; wait for 100 ns;
                        giris <= "00"; wait for 100 ns;
                        hatali := hatali + kontrol(alarmKodu = "0001" and toplamArac = 0,
                                                   "S7: 11 -> 00 atlamasi alarm verdi, arac sayilmadi");
                        wait for 200 ns;
                        alarmSil <= '1'; wait for 10 ns; alarmSil <= '0'; wait for 20 ns;
                        hatali := hatali + kontrol(alarm = '0' and girisBariyer = '0', "S7: alarm silindi, bariyer kapandi");

                    when 8 =>
                        report "========== S8 : Rampada hatali sensor sirasi ==========";
                        katA(2) <= '1'; katB(2) <= '1'; wait for 100 ns;
                        hatali := hatali + kontrol(alarmKodu = "0100", "S8: A ve B ayni anda doldu, kat alarmi");
                        katA(2) <= '0'; katB(2) <= '0'; wait for 100 ns;
                        alarmSil <= '1'; wait for 10 ns; alarmSil <= '0'; wait for 20 ns;
                        katA(0) <= '1'; wait for 100 ns; katA(0) <= '0'; katB(0) <= '1'; wait for 100 ns;
                        hatali := hatali + kontrol(alarmKodu = "0100", "S8: 10 -> 01 atlamasi, kat alarmi");
                        katB(0) <= '0'; wait for 100 ns;
                        alarmSil <= '1'; wait for 10 ns; alarmSil <= '0'; wait for 20 ns;
                        katA(1) <= '1'; wait for 100 ns; katB(1) <= '1'; wait for 100 ns;
                        katA(1) <= '0'; katB(1) <= '0'; wait for 100 ns;
                        hatali := hatali + kontrol(alarmKodu = "0100", "S8: 11 -> 00 atlamasi, kat alarmi");
                        beklenen := (0, 0, 0);
                        for k in 0 to KAT_SAYISI - 1 loop
                            izlenenKat <= k; wait for 10 ns;
                            hatali := hatali + kontrol(izlenenKatArac = beklenen(k),
                                                       "S8: kat " & integer'image(k) & " arac sayisi " & integer'image(beklenen(k)));
                        end loop;

                    when 9 =>
                        report "========== S9 : Zaman asimi ==========";
                        giris <= "10"; cikis <= "10"; katA(0) <= '1'; wait for 1400 ns;
                        hatali := hatali + kontrol(alarm = '0', "S9: 35 tik dolu kalan sensorler icin alarm yok");
                        wait for 400 ns;
                        hatali := hatali + kontrol(alarmKodu = "0111" and girisBariyer = '1' and cikisBariyer = '1',
                                                   "S9: 45 tikte uc kaynakta da alarm, bariyerler acik");
                        cikis <= "00"; wait for 100 ns;
                        alarmSil <= '1'; wait for 10 ns; alarmSil <= '0'; wait for 20 ns;
                        hatali := hatali + kontrol(alarmKodu = "0101", "S9: biten hata silindi, suren hatalar kaldi");
                        giris <= "00"; katA(0) <= '0'; wait for 300 ns;
                        alarmSil <= '1'; wait for 10 ns; alarmSil <= '0'; wait for 20 ns;
                        hatali := hatali + kontrol(alarm = '0' and girisBariyer = '0' and cikisBariyer = '0',
                                                   "S9: sensorler bosalinca bariyerler kapandi, alarm silindi");

                    when 10 =>
                        report "========== S10 : Acil durum ==========";
                        for i in 1 to 2 loop
                            for j in 1 to 4 loop giris <= ILERI(j); wait for 100 ns; end loop;
                            kat := atananKat;
                            for j in 1 to 4 loop katA(kat) <= ILERI(j)(1); katB(kat) <= ILERI(j)(0); wait for 100 ns; end loop;
                        end loop;
                        acil <= '1'; wait for 100 ns;
                        hatali := hatali + kontrol(girisBariyer = '1' and cikisBariyer = '1', "S10: iki bariyer de acildi");
                        for j in 1 to 4 loop katA(0) <= GERI(j)(1); katB(0) <= GERI(j)(0); wait for 100 ns; end loop;
                        for j in 1 to 4 loop cikis <= ILERI(j); wait for 100 ns; end loop;
                        hatali := hatali + kontrol(toplamArac = 1, "S10: acilde cikan arac sayildi");
                        beklenen := (0, 1, 0);
                        for k in 0 to KAT_SAYISI - 1 loop
                            izlenenKat <= k; wait for 10 ns;
                            hatali := hatali + kontrol(izlenenKatArac = beklenen(k),
                                                       "S10: kat " & integer'image(k) & " arac sayisi " & integer'image(beklenen(k)));
                        end loop;
                        wait for 2000 ns;
                        hatali := hatali + kontrol(girisBariyer = '1' and cikisBariyer = '1' and alarm = '0',
                                                   "S10: acil surdukce bariyerler acik");
                        acil <= '0'; wait for 100 ns;
                        hatali := hatali + kontrol(girisBariyer = '1' and cikisBariyer = '1',
                                                   "S10: acil bitince kapanma suresi bekleniyor");
                        wait for 200 ns;
                        hatali := hatali + kontrol(girisBariyer = '0' and cikisBariyer = '0', "S10: sure sonunda bariyerler kapandi");
                        for j in 1 to 4 loop katA(1) <= GERI(j)(1); katB(1) <= GERI(j)(0); wait for 100 ns; end loop;
                        for j in 1 to 4 loop cikis <= ILERI(j); wait for 100 ns; end loop;
                        hatali := hatali + kontrol(toplamArac = 0 and alarm = '0', "S10: sayaclar dogru kaldi");

                    when 11 =>
                        report "========== S11 : Acil durum sonrasinda dolu kalan sensor ==========";
                        acil <= '1'; wait for 100 ns;
                        giris <= "01"; cikis <= "10"; wait for 100 ns;
                        acil <= '0'; wait for 300 ns;
                        hatali := hatali + kontrol(girisBariyer = '1' and cikisBariyer = '1',
                                                   "S11: sensor dolu oldugu icin bariyerler kapanmadi");
                        wait for 1700 ns;
                        hatali := hatali + kontrol(alarmKodu = "0011", "S11: sensorler dolu kalinca zaman asimi alarmi");
                        giris <= "00"; cikis <= "00"; wait for 300 ns;
                        alarmSil <= '1'; wait for 10 ns; alarmSil <= '0'; wait for 20 ns;
                        hatali := hatali + kontrol(girisBariyer = '0' and cikisBariyer = '0' and alarm = '0',
                                                   "S11: sensorler bosalinca normale dondu");

                    when 12 =>
                        report "========== S12 : Bariyer altinda arac varken reset ==========";
                        giris <= "10"; cikis <= "10"; wait for 100 ns;
                        giris <= "11"; cikis <= "11"; wait for 100 ns;
                        rst <= '1'; wait for 50 ns;
                        hatali := hatali + kontrol(girisBariyer = '1' and cikisBariyer = '1',
                                                   "S12: reset sirasinda acik bariyerler acik kaldi");
                        rst <= '0'; wait for 100 ns;
                        giris <= "00"; cikis <= "00"; wait for 300 ns;
                        hatali := hatali + kontrol(girisBariyer = '0' and cikisBariyer = '0' and toplamArac = 0,
                                                   "S12: alan bosalinca kapandilar, yarim gecis sayilmadi");
                        alarmSil <= '1'; wait for 10 ns; alarmSil <= '0'; wait for 20 ns;
                        giris <= "01"; wait for 100 ns;
                        rst <= '1'; wait for 50 ns;
                        hatali := hatali + kontrol(girisBariyer = '0', "S12: kapali bariyer resette acilmadi");
                        rst <= '0'; wait for 50 ns;
                        giris <= "00"; wait for 100 ns;

                    when 13 =>
                        report "========== S13 : Reset ve acil durumun birlikte gelmesi ==========";
                        rst <= '1'; acil <= '1'; wait for 100 ns;
                        hatali := hatali + kontrol(girisBariyer = '1' and cikisBariyer = '1', "S13: rst=1, acil=1: bariyerler acik");
                        acil <= '0'; wait for 100 ns;
                        hatali := hatali + kontrol(girisBariyer = '1' and cikisBariyer = '1',
                                                   "S13: rst=1, acil=0: acik bariyerler hemen kapanmadi");
                        rst <= '0'; wait for 300 ns;
                        hatali := hatali + kontrol(girisBariyer = '0' and cikisBariyer = '0',
                                                   "S13: kapanma suresinden sonra kapandilar");

                    when 14 =>
                        report "========== S14 : Kapanma beklenirken ters yonde gecis ==========";
                        for j in 1 to 4 loop giris <= ILERI(j); wait for 100 ns; end loop;
                        giris <= "01"; wait for 100 ns;
                        giris <= "00"; wait for 100 ns;
                        hatali := hatali + kontrol(alarm = '0' and girisBariyer = '1', "S14: kisa geri yanasma hata degil");
                        giris <= "01"; wait for 100 ns;
                        giris <= "10"; wait for 100 ns;
                        hatali := hatali + kontrol(alarmKodu = "0001" and atamaGecerli = '0',
                                                   "S14: 01 -> 10 atlamasi alarm verdi, talep sayilmadi");
                        giris <= "00"; wait for 100 ns;
                        alarmSil <= '1'; wait for 10 ns; alarmSil <= '0'; wait for 20 ns;
                        giris <= "01"; wait for 100 ns;
                        giris <= "11"; wait for 100 ns;
                        hatali := hatali + kontrol(alarmKodu = "0001" and girisBariyer = '1',
                                                   "S14: ters gecis alarm verdi, bariyer acik");
                        giris <= "10"; wait for 100 ns;
                        hatali := hatali + kontrol(atamaGecerli = '0', "S14: ters gecisteki AB=10 yeni talep sayilmadi");
                        giris <= "00"; wait for 300 ns;
                        hatali := hatali + kontrol(girisBariyer = '0' and toplamArac = 1,
                                                   "S14: ters gecis sayilmadi, bariyer kapandi");
                        for j in 1 to 4 loop cikis <= ILERI(j); wait for 100 ns; end loop;
                        cikis <= "11"; wait for 100 ns;
                        hatali := hatali + kontrol(alarmKodu = "0011" and cikisBariyer = '1',
                                                   "S14: cikista 00 -> 11 atlamasi alarm verdi");
                        cikis <= "00"; wait for 300 ns;
                        hatali := hatali + kontrol(toplamArac = 0 and cikisBariyer = '0', "S14: atlama sayilmadi");

                    when 15 =>
                        report "========== S15 : Ayni anda olan gecisler ==========";
                        for j in 1 to 4 loop giris <= ILERI(j); wait for 100 ns; end loop;
                        for j in 1 to 4 loop katA(0) <= ILERI(j)(1); katB(0) <= ILERI(j)(0); wait for 100 ns; end loop;
                        for j in 1 to 4 loop katA(0) <= GERI(j)(1); katB(0) <= GERI(j)(0); wait for 100 ns; end loop;
                        for j in 1 to 4 loop giris <= ILERI(j); cikis <= ILERI(j); wait for 100 ns; end loop;
                        hatali := hatali + kontrol(toplamArac = 1 and alarm = '0',
                                                   "S15: ayni anda bir giris ve bir cikis, toplam 1 kaldi");
                        for j in 1 to 4 loop giris <= ILERI(j); wait for 100 ns; end loop;
                        for j in 1 to 4 loop
                            katA(1 downto 0) <= ILERI(j)(1) & ILERI(j)(1); katB(1 downto 0) <= ILERI(j)(0) & ILERI(j)(0); wait for 100 ns;
                        end loop;
                        beklenen := (1, 1, 0);
                        for k in 0 to KAT_SAYISI - 1 loop
                            izlenenKat <= k; wait for 10 ns;
                            hatali := hatali + kontrol(izlenenKatArac = beklenen(k),
                                                       "S15: kat " & integer'image(k) & " arac sayisi " & integer'image(beklenen(k)));
                        end loop;
                        hatali := hatali + kontrol(toplamArac = 2 and alarm = '0', "S15: iki katta ayni anda giris dogru sayildi");

                    when 16 =>
                        report "========== S16 : Art arda gelen araclar ve kapasite siniri ==========";
                        for i in 1 to 28 loop
                            for j in 1 to 4 loop giris <= ILERI(j); wait for 100 ns; end loop;
                            kat := atananKat;
                            for j in 1 to 4 loop katA(kat) <= ILERI(j)(1); katB(kat) <= ILERI(j)(0); wait for 100 ns; end loop;
                        end loop;
                        beklenen := (10, 9, 9);
                        for k in 0 to KAT_SAYISI - 1 loop
                            izlenenKat <= k; wait for 10 ns;
                            hatali := hatali + kontrol(izlenenKatArac = beklenen(k),
                                                       "S16: kat " & integer'image(k) & " arac sayisi " & integer'image(beklenen(k)));
                        end loop;
                        for j in 1 to 4 loop giris <= ILERI(j); wait for 100 ns; end loop;
                        hatali := hatali + kontrol(atananKat = 1, "S16: 29. araca kat 1 atandi");
                        for j in 1 to 4 loop giris <= ILERI(j); wait for 100 ns; end loop;
                        hatali := hatali + kontrol(atananKat = 2, "S16: 29. arac yoldayken 30. araca kat 2 atandi");
                        giris <= "10"; wait for 100 ns;
                        hatali := hatali + kontrol(kirmiziIsik = '1' and toplamArac = 30, "S16: 31. arac reddedildi");
                        giris <= "00"; wait for 100 ns;
                        for j in 1 to 4 loop katA(1) <= ILERI(j)(1); katB(1) <= ILERI(j)(0); wait for 100 ns; end loop;
                        for j in 1 to 4 loop katA(2) <= ILERI(j)(1); katB(2) <= ILERI(j)(0); wait for 100 ns; end loop;
                        beklenen := (10, 10, 10);
                        for k in 0 to KAT_SAYISI - 1 loop
                            izlenenKat <= k; wait for 10 ns;
                            hatali := hatali + kontrol(izlenenKatArac = beklenen(k),
                                                       "S16: kat " & integer'image(k) & " arac sayisi " & integer'image(beklenen(k)));
                        end loop;
                        hatali := hatali + kontrol(alarm = '0', "S16: hicbir kat tasmadi");

                    when 17 =>
                        report "========== S17 : Dolu otoparkta bekleyen arac ==========";
                        for i in 1 to 30 loop
                            for j in 1 to 4 loop giris <= ILERI(j); wait for 100 ns; end loop;
                            kat := atananKat;
                            for j in 1 to 4 loop katA(kat) <= ILERI(j)(1); katB(kat) <= ILERI(j)(0); wait for 100 ns; end loop;
                        end loop;
                        giris <= "10"; wait for 100 ns;
                        hatali := hatali + kontrol(kirmiziIsik = '1' and girisBariyer = '0', "S17: 31. arac kirmizi isikta bekliyor");
                        for j in 1 to 4 loop katA(2) <= GERI(j)(1); katB(2) <= GERI(j)(0); wait for 100 ns; end loop;
                        for j in 1 to 4 loop cikis <= ILERI(j); wait for 100 ns; end loop;
                        hatali := hatali + kontrol(girisBariyer = '1' and kirmiziIsik = '0' and atananKat = 2,
                                                   "S17: yer acilinca arac kabul edildi, kat 2 atandi");
                        giris <= "11"; wait for 100 ns;
                        giris <= "01"; wait for 100 ns;
                        giris <= "00"; wait for 100 ns;
                        for j in 1 to 4 loop katA(2) <= ILERI(j)(1); katB(2) <= ILERI(j)(0); wait for 100 ns; end loop;
                        hatali := hatali + kontrol(toplamArac = 30 and alarm = '0', "S17: arac iceri alindi, toplam 30");

                    when 18 =>
                        report "========== S18 : Sayim hatalari ==========";
                        for j in 1 to 4 loop cikis <= ILERI(j); wait for 100 ns; end loop;
                        hatali := hatali + kontrol(toplamArac = 0 and alarmKodu = "1000",
                                                   "S18: bos otoparktan cikis, toplam eksiye dusmedi, sayim alarmi");
                        alarmSil <= '1'; wait for 10 ns; alarmSil <= '0'; wait for 20 ns;
                        for j in 1 to 4 loop katA(1) <= GERI(j)(1); katB(1) <= GERI(j)(0); wait for 100 ns; end loop;
                        hatali := hatali + kontrol(alarmKodu = "1000", "S18: bos kattan cikis, sayim alarmi");
                        alarmSil <= '1'; wait for 10 ns; alarmSil <= '0'; wait for 20 ns;
                        hatali := hatali + kontrol(alarm = '0', "S18: alarm silindi");
                        for j in 1 to 4 loop katA(0) <= ILERI(j)(1); katB(0) <= ILERI(j)(0); wait for 100 ns; end loop;
                        alarmSil <= '1'; wait for 10 ns; alarmSil <= '0'; wait for 20 ns;
                        hatali := hatali + kontrol(alarmKodu = "1000", "S18: kat toplami toplam araci asti, alarm silinemedi");
                        for j in 1 to 4 loop katA(0) <= GERI(j)(1); katB(0) <= GERI(j)(0); wait for 100 ns; end loop;
                        alarmSil <= '1'; wait for 10 ns; alarmSil <= '0'; wait for 20 ns;
                        hatali := hatali + kontrol(alarm = '0', "S18: sayaclar tutarli olunca alarm silindi");
                        beklenen := (0, 0, 0);
                        for k in 0 to KAT_SAYISI - 1 loop
                            izlenenKat <= k; wait for 10 ns;
                            hatali := hatali + kontrol(izlenenKatArac = beklenen(k),
                                                       "S18: kat " & integer'image(k) & " arac sayisi " & integer'image(beklenen(k)));
                        end loop;

                    when 19 =>
                        report "========== S19 : Surucunun atanan kata gitmemesi ==========";
                        for j in 1 to 4 loop giris <= ILERI(j); wait for 100 ns; end loop;
                        for j in 1 to 4 loop katA(1) <= ILERI(j)(1); katB(1) <= ILERI(j)(0); wait for 100 ns; end loop;
                        hatali := hatali + kontrol(atananKat = 0 and alarm = '0', "S19: kat 0 atanan arac kat 1'e gitti");
                        beklenen := (0, 1, 0);
                        for k in 0 to KAT_SAYISI - 1 loop
                            izlenenKat <= k; wait for 10 ns;
                            hatali := hatali + kontrol(izlenenKatArac = beklenen(k),
                                                       "S19: kat " & integer'image(k) & " arac sayisi " & integer'image(beklenen(k)));
                        end loop;
                        for j in 1 to 4 loop giris <= ILERI(j); wait for 100 ns; end loop;
                        hatali := hatali + kontrol(atananKat = 0,
                                                   "S19: yolda arac kalmadigi icin sonraki araca yine bos kat 0 atandi");
                        for j in 1 to 4 loop katA(0) <= ILERI(j)(1); katB(0) <= ILERI(j)(0); wait for 100 ns; end loop;
                        beklenen := (1, 1, 0);
                        for k in 0 to KAT_SAYISI - 1 loop
                            izlenenKat <= k; wait for 10 ns;
                            hatali := hatali + kontrol(izlenenKatArac = beklenen(k),
                                                       "S19: kat " & integer'image(k) & " arac sayisi " & integer'image(beklenen(k)));
                        end loop;

                    when others => null;
                end case;
                wait for 300 ns;
            end if;
        end loop;

        report "SONUC: " & integer'image(hatali) & " kontrol HATALI";
        if hatali = 0 then
            report "SONUC: TUM TESTLER BASARILI";
        end if;
        simBitti <= true;
        wait;
    end process;

end test;
