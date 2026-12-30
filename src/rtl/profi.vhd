-------------------------------------------------------------------------------------------------------------------
-- 
-- 
-- #       #######                                                 #                                               
-- #                                                               #                                               
-- #                                                               #                                               
-- ############### ############### ############### ############### ############### ############### ############### 
-- #             #               # #                             # #             #               # #               
-- #             # ############### #               ############### #             # ############### ############### 
-- #             # #             # #               #             # #             # #             #               # 
-- #             # ############### #               ############### ############### ############### ############### 
--                                                                                                                 
--         ####### ####### ####### #######                                         ############### ############### 
--                                                                                 #               #             # 
--                                                                                 #   ########### #             # 
--                                                                                 #             # #             # 
-- https://github.com/andykarpov/karabas-go                                        ############### ############### 
--
-- FPGA Profi (Karabas Pro) core (blackbox) for Karabas Go & Karabas Go Mini
--
-- @author Andy Karpov <https://github.com/andykarpov>
-- @author Oleh Starychenko <https://github.com/solegstar>
-- @author Oleh Chastukhin <https://github.com/Caasper911>
-- @author Alexander Sharihin <https://github.com/nihirash>
-- @author Doctor Max <https://github.com/drmax-gc>
-- EU, 2024, 2025, 2026

------------------------------------------------------------------------------------------------------------------

library IEEE; 
use IEEE.std_logic_1164.all; 
use IEEE.std_logic_unsigned.all;
use IEEE.numeric_std.all; 

library unisim;
use unisim.vcomponents.all;

entity profi is
generic(
	ENABLE_FDD: integer := 1;
	ENABLE_GS : integer := 1;
	ENABLE_OPL3 : integer := 1;
	ENABLE_SAA : integer := 1;
	ENABLE_SERIAL_MOUSE : integer :=1;
	NUM_KEYS : integer := 4;
	USE_T80s : integer := 1;
	BURST_MAX_MHZ : integer := 0; -- burst transfers from the mcu, see kg_mcu
	SOFTSW_LAYOUT : integer := 0; -- OSD items: 0 Go (core.json), 1 Mini / Mini G (core_mini.json, core_minig.json)
	LINK : integer := 1 -- the MCU link: 1 kg_mcu + the overlay of the core, 2 kg_mcu2 (karabas-go-firmware docs/link_v2.md): the OSD and the icons by kg_l2_osd_overlay in the top
);
port ( 
	 
	-- clock
	CLK_50MHZ : in  STD_LOGIC;
	CLK_BUS : buffer std_logic;
	CLK_SDR : buffer std_logic;
	CLK_12: buffer std_logic;
	CLK_8 : buffer std_logic;
	
	RESET : buffer std_logic;
	ARESET : buffer std_logic;
	KB_RESET : buffer std_logic;

	-- uart
	UART_RX 	: in   STD_LOGIC;
	UART_TX 	: out  STD_LOGIC;
	UART_CTS : out  STD_LOGIC;

	-- sram
	MA : out  STD_LOGIC_VECTOR (20 downto 0);
	MD : inout  STD_LOGIC_VECTOR (15 downto 0);
	MWR_N : out  STD_LOGIC_VECTOR (1 downto 0);
	MRD_N : out  STD_LOGIC_VECTOR (1 downto 0);

	-- sdram
	SDR_BA : out  STD_LOGIC_VECTOR (1 downto 0);
	SDR_A : out  STD_LOGIC_VECTOR (12 downto 0);
	SDR_CLK : out  STD_LOGIC;
	SDR_DQM : out  STD_LOGIC_VECTOR (1 downto 0);
	SDR_WE_N : out  STD_LOGIC;
	SDR_CAS_N : out  STD_LOGIC;
	SDR_RAS_N : out  STD_LOGIC;
	SDR_DQ : inout  STD_LOGIC_VECTOR (15 downto 0);

	-- sd card
	SD_CS_N : out  STD_LOGIC := '1';
	SD_DI : out  STD_LOGIC := '1';
	SD_DO : in  STD_LOGIC;
	SD_CLK : out  STD_LOGIC := '1';
	SD_DET_N : in  STD_LOGIC;

	-- rgb
	RGB_CLK : buffer std_logic;
	VGA_CLK : buffer std_logic;
	RGB : buffer std_logic_vector(8 downto 0);
	RGB_HS : buffer std_logic;
	RGB_VS : buffer std_logic;
	RGB_BLANK : buffer std_logic;
	RGB_FRAME: out std_logic;
	RGB_PIXEL : out std_logic;
	SCANDOUBLER : out std_logic;
	VMODE : buffer std_logic_vector(3 downto 0);
	DVI_ONLY : out std_logic;

	-- cf card
	WA : out  STD_LOGIC_VECTOR (2 downto 0);
	WCS_N : out  STD_LOGIC_VECTOR(1 downto 0);
	WRD_N : out  STD_LOGIC;
	WWR_N : out  STD_LOGIC;
	WRESET_N : out  STD_LOGIC;
	WD : inout  STD_LOGIC_VECTOR (15 downto 0);

	-- audio
	TAPE_IN : in  STD_LOGIC;
	TAPE_OUT : out  STD_LOGIC;
	BEEPER	: out STD_LOGIC;
	AUDIO_L : out STD_LOGIC_VECTOR(15 downto 0);
	AUDIO_R : out STD_LOGIC_VECTOR(15 downto 0);

	-- adc
	ADC_CLK : out STD_LOGIC;
	ADC_L : in std_logic_vector(23 downto 0) := (others => '0');
	ADC_R : in std_logic_vector(23 downto 0) := (others => '0');
	
	-- esp32 i2s audio in
	ESP_L	: in std_logic_vector(15 downto 0) := (others => '0');
	ESP_R : in std_logic_vector(15 downto 0) := (others => '0');

	-- mcu
	MCU_CS_N : in  STD_LOGIC;
	MCU_SCK : in  STD_LOGIC;
	MCU_MOSI : in  STD_LOGIC;
	MCU_MISO : out  STD_LOGIC;
	MCU_IO : in  std_logic_vector(3 downto 0);
	MCU_BURST_CS_N : in std_logic := '1';   -- burst transfers (karabas-go-firmware docs/burst_protocol.md)
	MCU_BURST_READY : out std_logic;
	-- link v2 (LINK 2): the interrupt line, the bitmap OSD and the activity icons for kg_l2_osd_overlay
	MCU_INT : out std_logic;
	OSD_WR : out std_logic;
	OSD_WADDR : out std_logic_vector(11 downto 0);
	OSD_WDATA : out std_logic_vector(7 downto 0);
	OSD_EN : out std_logic;
	OSD_FG : out std_logic_vector(23 downto 0);
	OSD_BG : out std_logic_vector(23 downto 0);
	OSD_ALPHA : out std_logic_vector(1 downto 0);
	OSD_PX : out std_logic_vector(4 downto 0);
	OSD_PY : out std_logic_vector(3 downto 0);
	OSD_PW : out std_logic_vector(5 downto 0);
	OSD_PH : out std_logic_vector(4 downto 0);
	OSD_PLACE : out std_logic_vector(1 downto 0);
	OSD_ZOOM : out std_logic;
	ICON_ON : out std_logic_vector(7 downto 0);  -- 0 floppy, 1 SD card, 2 CF / HDD
	ICON_ACT : out std_logic_vector(7 downto 0);

	-- midi
	MIDI_TX : out std_logic;
	MIDI_RESET_N : out std_logic;

	-- floppy
	FDC_INDEX : in  STD_LOGIC;
	FDC_DRIVE : out  STD_LOGIC_VECTOR (1 downto 0);
	FDC_MOTOR : out  STD_LOGIC;
	FDC_DIR : out  STD_LOGIC;
	FDC_STEP : out  STD_LOGIC;
	FDC_WDATA : out  STD_LOGIC;
	FDC_WGATE : out  STD_LOGIC;
	FDC_TR00 : in  STD_LOGIC;
	FDC_WPRT : in  STD_LOGIC;
	FDC_RDATA : in  STD_LOGIC;
	FDC_SIDE_N : out  STD_LOGIC
);
end profi;

architecture Behavioral of profi is

-- CPU
signal cpu_reset_n		: std_logic;
signal cpu_a_bus			: std_logic_vector(15 downto 0);
signal cpu_do_bus			: std_logic_vector(7 downto 0);
signal cpu_di_bus			: std_logic_vector(7 downto 0);
signal cpu_mreq_n			: std_logic;
signal cpu_iorq_n			: std_logic;
signal cpu_wr_n			: std_logic;
signal cpu_rd_n			: std_logic;
signal cpu_int_n			: std_logic;
signal cpu_inta_n			: std_logic;
signal cpu_m1_n			: std_logic;
signal cpu_rfsh_n			: std_logic;
signal cpu_mult			: std_logic_vector(1 downto 0);
signal cpu_mem_wr			: std_logic;
signal cpu_mem_rd			: std_logic;
signal cpu_nmi_n			: std_logic;
signal cpu_wait_n 		: std_logic := '1';
signal cpu_wait 			: std_logic;

-- Port
signal port_xxfe_reg		: std_logic_vector(7 downto 0) := "00000000";
signal port_7ffd_reg		: std_logic_vector(7 downto 0) := "00000000";
signal port_1ffd_reg		: std_logic_vector(7 downto 0) := "00000000";
signal port_dffd_reg		: std_logic_vector(7 downto 0) := "00000000";
signal port_xx7e_reg		: std_logic_vector(7 downto 0) := "00000000";
signal port_008b_reg		: std_logic_vector(7 downto 0) := "00000000";
signal port_018b_reg		: std_logic_vector(7 downto 0) := "00000000";
signal port_028b_reg		: std_logic_vector(7 downto 0) := "00000000";

-------------8B_PORT------------------
signal rom0					: std_logic;
signal rom1					: std_logic;
signal rom2					: std_logic;
signal rom3					: std_logic;
signal rom4					: std_logic;
signal rom5					: std_logic;
signal ram0					: std_logic;
signal ram1					: std_logic;
signal ram2					: std_logic;
signal ram3					: std_logic;
signal ram4					: std_logic;
signal ram5					: std_logic;
signal ram6					: std_logic;
signal ram7					: std_logic;
signal onrom				: std_logic;
signal unlock_128			: std_logic;
signal turbo_mode			: std_logic_vector(1 downto 0) := "00";
signal lock_dffd			: std_logic;
signal sound_off			: std_logic;
signal hdd_type			: std_logic;
signal fdc_swap			: std_logic;
signal hdd_off				: std_logic;
signal hdd_active			: std_logic;

-- Keyboard
signal kb_do_bus			: std_logic_vector(5 downto 0);
--signal kb_reset 			: std_logic := '0'; -- outer
signal kb_gs_reset   	: std_logic := '0';
signal kb_nmi 				: std_logic := '0';
signal kb_turbo 			: std_logic_vector(1 downto 0) := "00";
signal kb_turbo_old		: std_logic_vector(1 downto 0) := "00";
signal kb_pause 			: std_logic := '0';
signal joy_type 			: std_logic := '0';
signal joy_mode 			: std_logic_vector(2 downto 0) := "000";
signal kb_loaded 			: std_logic := '0';
signal kb_screen_mode	: std_logic_vector(1 downto 0) := "00";

-- Kempston Joy
signal joy_bus 			: std_logic_vector(7 downto 0) := "00000000";

-- Absolute Mouse
signal ms_x					: std_logic_vector(7 downto 0);
signal ms_y					: std_logic_vector(7 downto 0);
signal ms_z					: std_logic_vector(3 downto 0);
signal ms_b					: std_logic_vector(2 downto 0);

-- USB HID Mouse report
signal hid_ms_x 			: std_logic_vector(7 downto 0);
signal hid_ms_y			: std_logic_vector(7 downto 0);
signal hid_ms_z			: std_logic_vector(3 downto 0);
signal hid_ms_b			: std_logic_vector(2 downto 0);
signal hid_ms_upd 		: std_logic;
signal ms_present 		: std_logic := '0';

-- Video
signal vid_a_bus			: std_logic_vector(13 downto 0);
signal vid_di_bus			: std_logic_vector(7 downto 0);
signal vid_do_bus 		: std_logic_vector(7 downto 0);
signal vid_rd 				: std_logic := '0';

signal vid_hsync			: std_logic;
signal vid_vsync			: std_logic;
signal vid_blank     	: std_logic;
signal vid_pix_start 	: std_logic;
signal vid_int				: std_logic;
signal vid_pff_cs			: std_logic;
signal vid_int_n        : std_logic;
signal vid_int_ack      : std_logic := '0';
signal vid_attr			: std_logic_vector(7 downto 0);
signal vid_rgb				: std_logic_vector(8 downto 0);
signal vid_rgb_osd 		: std_logic_vector(8 downto 0);
signal vid_scandoubler_enable : std_logic := '1';
signal vid_active 		: std_logic;
signal vid_lock 			: std_logic;
--signal vmode 				: std_logic_vector(3 downto 0) := "0000"; -- outer

signal hdmi_blank			: std_logic;
signal hdmi_vsync			: std_logic;
signal hdmi_hsync 		: std_logic;
signal hdmi_rgb			: std_logic_vector(23 downto 0);

-- OSD overlay
signal osd_command 		: std_logic_vector(15 downto 0);

-- SOFT switches command
signal softsw_command	: std_logic_vector(15 downto 0);
signal softsw_regs		: std_logic_vector(21*8-1 downto 0);
signal kb_tape_mon		: std_logic_vector(1 downto 0);   -- Tape monitor (index 20): 0 off, 1 in, 2 out, 3 both
signal tape_mon_sample	: std_logic_vector(15 downto 0);

-- MCU file mounter
signal mcu_img_mounted    : std_logic_vector(7 downto 0);
signal mcu_img_size       : std_logic_vector(63 downto 0);
signal mcu_img_data_wr    : std_logic;
signal mcu_img_data_addr  : std_logic_vector(8 downto 0);
signal mcu_img_data       : std_logic_vector(7 downto 0);
signal mcu_img_result_wr  : std_logic;
signal mcu_img_result     : std_logic_vector(7 downto 0);
signal mcu_img_sum        : std_logic_vector(15 downto 0);
signal mcu_img_q_wr       : std_logic;
signal mcu_img_q_di       : std_logic_vector(23 downto 0);
signal mcu_img_q_ack      : std_logic;
signal mcu_img_phys_wr    : std_logic;
signal mcu_img_phys       : std_logic_vector(15 downto 0);

-- SDC sector interface
signal sdc_img_mounted    : std_logic_vector(7 downto 0);
signal sdc_img_size       : std_logic_vector(63 downto 0);
signal sdc_rd             : std_logic_vector(7 downto 0);
signal sdc_wr             : std_logic_vector(7 downto 0);
signal sdc_sector         : std_logic_vector(31 downto 0);
signal sdc_busy           : std_logic;
signal sdc_done           : std_logic;
signal sdc_error          : std_logic;
signal sdc_slot           : std_logic_vector(2 downto 0);
signal sdc_byte_in_strobe : std_logic;
signal sdc_byte_addr      : std_logic_vector(8 downto 0);
signal sdc_byte_in_data   : std_logic_vector(7 downto 0);
signal sdc_byte_out_data  : std_logic_vector(7 downto 0);
signal sdc_active         : std_logic;

-- HDF ATA device (slots 4 and 5)
signal hdf_rd             : std_logic_vector(1 downto 0);
signal hdf_wr             : std_logic_vector(1 downto 0);
signal hdf_sector         : std_logic_vector(31 downto 0);
signal hdf_out_data       : std_logic_vector(7 downto 0);
signal hdf_dout           : std_logic_vector(15 downto 0);
signal hdf_dev            : std_logic;
signal hdf_dev1_here      : std_logic;
signal hdf_led            : std_logic;
signal hdf_own            : std_logic;
signal cf_sel             : std_logic;
signal dev0_en            : std_logic;
signal sw_hdd             : std_logic;
signal hdf_sdc_busy       : std_logic;
signal hdf_sdc_done       : std_logic;
signal hdf_sdc_byte_in_strobe : std_logic;
signal ata_rst            : std_logic;

-- Internal IDE signals
signal ide_a              : std_logic_vector(2 downto 0);
signal ide_cs_n           : std_logic_vector(1 downto 0);
signal ide_rd_n           : std_logic;
signal ide_wr_n           : std_logic;
signal ide_reset_n        : std_logic;
signal ide_d              : std_logic_vector(15 downto 0);

-- loader
signal loader_act			: std_logic := '0';
signal loader_ram_do		: std_logic_vector(7 downto 0);
signal loader_ram_a		: std_logic_vector(31 downto 0);
signal loader_ram_wr 	: std_logic := '0';

-- Z-Controller
signal zc_do_bus			: std_logic_vector(7 downto 0);
signal zc_spi_start		: std_logic;
signal zc_wr_en			: std_logic;
signal zc_rd_en			: std_logic;
signal port77_wr			: std_logic;
signal zc_busy				: std_logic;

signal zc_cs_n				: std_logic;
signal zc_sclk				: std_logic;
signal zc_mosi				: std_logic;
signal zc_miso				: std_logic;

-- Nemo IDE
signal nemoide_en 		: std_logic;

--- DivMMC
signal divmmc_en			: std_logic;
signal automap				: std_logic;
signal port_e3_reg   	: std_logic_vector(7 downto 0);
signal mapcond 			: std_logic;

-- MC146818A RTC
signal mc146818_wr		: std_logic;
signal mc146818_rd		: std_logic;
signal mc146818_a_bus	: std_logic_vector(7 downto 0);
signal mc146818_do_bus	: std_logic_vector(7 downto 0);
signal mc146818_busy		: std_logic;
signal port_eff7_reg		: std_logic_vector(7 downto 0);

-- Port selectors
signal fd_port 			: std_logic;
signal fd_sel 				: std_logic;
signal cs_xxfe 			: std_logic := '0'; 
signal cs_eff7 			: std_logic := '0';
signal cs_7ffd 			: std_logic := '0';
signal cs_1ffd 			: std_logic := '0';
signal cs_dffd 			: std_logic := '0';
signal cs_fffd 			: std_logic := '0';
signal cs_xxfd 			: std_logic := '0';
signal cs_xx7e 			: std_logic := '0';
signal cs_xx87 			: std_logic := '0';
signal cs_xxA7 			: std_logic := '0';
signal cs_xxC7 			: std_logic := '0';
signal cs_xxE7 			: std_logic := '0';
signal cs_xx67 			: std_logic := '0';
signal cs_rtc_ds 			: std_logic := '0';
signal cs_rtc_as 			: std_logic := '0';
-- Gluk (EFF7 bit 7, DFF7 / BFF7) and the I2C ports of ZX Next (103B / 113B) for esxDOS: on when the DivMMC memory is
-- mapped (esxDOS runs) or outside the DOS / CP/M modes. dos_act stays 1 in BASIC (set by reset and NMI, cleared only by
-- an M1 at >= 4000h), so then the short decoders of the FDC (RT_F1: xx3B, RT_F2: xxF7) are live: they do not answer
-- these full addresses while spec_io = 1 (nx_take)
signal spec_io			: std_logic;
signal nx_take			: std_logic;
signal rtc_dm_bin		: std_logic := '0';
signal nx_oe			: std_logic;
signal nx_do			: std_logic_vector(7 downto 0);
signal nx_rtc_a		: std_logic_vector(7 downto 0);
signal nx_rtc_di		: std_logic_vector(7 downto 0);
signal nx_rtc_wr		: std_logic;
signal rtc_a_mux		: std_logic_vector(7 downto 0);
signal rtc_di_mux		: std_logic_vector(7 downto 0);
signal rtc_wr_n		: std_logic;
signal cs_008b				: std_logic := '0';
signal cs_018b				: std_logic := '0';
signal cs_028b				: std_logic := '0';

-- Profi FDD ports
signal fdd_cs_pff_n		: std_logic;
signal fdd_cs_n			: std_logic;

signal RT_F2_1          : std_logic;
signal RT_F2_2          : std_logic;
signal RT_F2_3          : std_logic;
signal RT_F1_1          : std_logic;
signal RT_F1_2          : std_logic;
signal RT_F1            : std_logic;
signal P0               : std_logic;

-- TurboSound
signal ts_do_bus			: std_logic_vector(7 downto 0);
signal ssg_cn0_a			: std_logic_vector(7 downto 0);
signal ssg_cn0_b			: std_logic_vector(7 downto 0);
signal ssg_cn0_c			: std_logic_vector(7 downto 0);
signal ssg_cn1_a			: std_logic_vector(7 downto 0);
signal ssg_cn1_b			: std_logic_vector(7 downto 0);
signal ssg_cn1_c			: std_logic_vector(7 downto 0);
signal ssg_cn0_fm			: std_logic_vector(15 downto 0);
signal ssg_cn1_fm			: std_logic_vector(15 downto 0);
signal ssg_fm_ena 		: std_logic;
signal ts_bdir 			: std_logic;
signal ts_bc1				: std_logic;

-- Covox
signal covox_a				: std_logic_vector(7 downto 0);
signal covox_b				: std_logic_vector(7 downto 0);
signal covox_c				: std_logic_vector(7 downto 0);
signal covox_d				: std_logic_vector(7 downto 0);
signal covox_fb			: std_logic_vector(7 downto 0);

-- Output audio
signal audio_mix_l		: std_logic_vector(15 downto 0);
signal audio_mix_r		: std_logic_vector(15 downto 0);

-- SAA1099
signal saa_wr_n			: std_logic;
signal saa_out_l			: std_logic_vector(7 downto 0);
signal saa_out_r			: std_logic_vector(7 downto 0);

-- gs
signal gs_l 				: std_logic_vector(14 downto 0) := (others => '0');
signal gs_r 				: std_logic_vector(14 downto 0) := (others => '0');
signal gs_out_l, gs_out_r : std_logic_vector(14 downto 0);
signal gs_out_s1, gs_out_s2 : std_logic_vector(29 downto 0) := (others => '0');
signal gs_reset_a			: std_logic;
signal gs_reset_s			: std_logic_vector(1 downto 0) := "11";
signal gs_oe 				: std_logic := '0';
signal gs_wait_n			 : std_logic;
signal gs_do_bus	 		: std_logic_vector(7 downto 0);

signal gs_access      		: std_logic;
signal gs_access_prev   		: std_logic := '0';
signal cpu_wait_gs_io    		: std_logic := '0';

-- gs memory
signal gs_mem_a			: std_logic_vector(20 downto 0);
signal gs_mem_di			: std_logic_vector(7 downto 0);
signal gs_mem_do			: std_logic_vector(7 downto 0);
signal gs_mem_rd_n		: std_logic;
signal gs_mem_wr_n		: std_logic;
signal gs_mem_rfsh_n		: std_logic;
signal gs_mem_mreq			:std_logic;

-- adc
--signal adc_l 				: std_logic_vector(23 downto 0); -- outer
--signal adc_r 				: std_logic_vector(23 downto 0); -- outer

-- opl3
signal opl3_l				: std_logic_vector(15 downto 0);
signal opl3_r				: std_logic_vector(15 downto 0);
signal opl3_port_cs		: std_logic := '0';
signal opl3_cs_n			: std_logic := '1';
signal opl3_do_bus		: std_logic_vector(7 downto 0);

-- CLOCK
--signal clk_bus				: std_logic; -- outer
--signal clk_8 				: std_logic; -- outer
signal clk_vid 			: std_logic;
signal clk_gs				: std_logic;
--signal clk_sdr 			: std_logic; -- outer
--signal clk_12        	: std_logic; -- outer
signal clk_rgb 			: std_logic;
signal clk_vga 			: std_logic;
signal clk_adc				: std_logic;

signal ena_div2			: std_logic := '0';
signal ena_div4			: std_logic := '0';
signal ena_div8			: std_logic := '0';
signal ena_div16			: std_logic := '0';
signal ena_div2n			: std_logic := '0';
signal ena_div4n			: std_logic := '0';
signal ena_div8n			: std_logic := '0';
signal ena_div16n			: std_logic := '0';
signal ena_cpu 			: std_logic := '0';
signal ena_cpu_n			: std_logic := '0';
signal ena_rgb				: std_logic := '0';
signal ce_14				: std_logic := '0';
signal ce_8					: std_logic := '0';

-- System
--signal reset				: std_logic; -- outer
--signal areset				: std_logic; -- outer
signal dos_act				: std_logic := '1';
signal dos_pre				: std_logic := '0';
signal dos_rom				: std_logic;
signal selector			: std_logic_vector(7 downto 0);
signal mux					: std_logic_vector(3 downto 0);
signal speaker 			: std_logic := '0';
signal ram_do_bus 		: std_logic_vector(7 downto 0);
signal ram_oe_n 			: std_logic := '1';
signal ext_rom_bank  	: std_logic_vector(1 downto 0) := "00";
signal ext_rom_bank_pq	: std_logic_vector(1 downto 0) := "00";
signal max_turbo 			: std_logic_vector(1 downto 0) := "11";

signal port_xx87_reg 	: std_logic_vector(7 downto 0);
signal port_xxA7_reg 	: std_logic_vector(7 downto 0);
signal port_xxC7_reg 	: std_logic_vector(7 downto 0);
signal port_xxE7_reg 	: std_logic_vector(7 downto 0);
signal port_xx67_reg 	: std_logic_vector(7 downto 0);

-- ZXUNO regs / UART ports
signal zxuno_regrd      : std_logic;
signal zxuno_regwr      : std_logic;
signal zxuno_addr       : std_logic_vector(7 downto 0);
signal zxuno_regaddr_changed : std_logic;
signal zxuno_addr_oe_n  : std_logic;
signal zxuno_addr_to_cpu: std_logic_vector(7 downto 0);
signal zxuno_uart_do_bus : std_logic_vector(7 downto 0);
signal zxuno_uart_oe_n   : std_logic;
signal zxuno_uart_tx     : std_logic;
signal zxuno_uart_cts    : std_logic;

-- ZIFI UART 
signal zifi_do_bus 		: std_logic_vector(7 downto 0);
signal zifi_oe_n   		: std_logic := '1';
signal zifi_uart_tx 		: std_logic;
signal zifi_uart_cts 	: std_logic;
signal zifi_api_enabled : std_logic;
signal cpu_wait_zifi_usb : std_logic;

-- USB UART
signal usb_uart_rx_data : std_logic_vector(7 downto 0);
signal usb_uart_rx_idx 	: std_logic_vector(7 downto 0);
signal usb_uart_tx_data : std_logic_vector(7 downto 0);
signal usb_uart_tx_wr 	: std_logic;


-- serial mouse 
signal serial_ms_do_bus : std_logic_vector(7 downto 0);
signal serial_ms_oe_n 	: std_logic := '1';
signal serial_ms_int_n 	: std_logic := '1';

-- profi special signals
signal cpm 					: std_logic := '0';
signal worom 				: std_logic := '0';
signal ds80 				: std_logic := '0';
signal scr 					: std_logic := '0';
signal sco 					: std_logic := '0';
signal rom14 				: std_logic := '0';
signal gx0 					: std_logic := '0';

-- memory contention
signal count_block 		: std_logic := '0';
signal memory_contention : std_logic := '0';

-- usb hid keyboard
signal hid_kb_status 	: std_logic_vector(7 downto 0);
signal hid_kb_dat0 		: std_logic_vector(7 downto 0);
signal hid_kb_dat1 		: std_logic_vector(7 downto 0);
signal hid_kb_dat2 		: std_logic_vector(7 downto 0);
signal hid_kb_dat3 		: std_logic_vector(7 downto 0);
signal hid_kb_dat4 		: std_logic_vector(7 downto 0);
signal hid_kb_dat5 		: std_logic_vector(7 downto 0);

-- sega gamepads / atari joy from mcu
signal joy_l 				: std_logic_vector(12 downto 0);
signal joy_r 				: std_logic_vector(12 downto 0);

-- keyboard switches
signal kb_vsync 			: std_logic := '0'; -- 50 Hz only in mini go
signal kb_joy_type_l 	: std_logic_vector(2 downto 0) := "000";
signal kb_joy_type_r 	: std_logic_vector(2 downto 0) := "000";
signal kb_keycode 		: std_logic_vector(7 downto 0) := x"FF";
signal kb_rom_bank 		: std_logic_vector(1 downto 0) := "00";
signal prev_kb_rom_bank : std_logic_vector(1 downto 0) := "00";
signal rom_bank_reset 	: std_logic := '0';
signal kb_covox 			: std_logic := '0';
signal kb_psg_mix 		: std_logic_vector(1 downto 0) := "00";
signal kb_psg_type 		: std_logic := '0';
signal kb_video 			: std_logic := '0'; -- 31 kHz only in mini go
signal kb_swap_fdd 		: std_logic := '0'; -- disabled in mini go
signal kb_divmmc_en 		: std_logic := '0';
signal prev_kb_divmmc_en 		: std_logic := '0';
signal kb_nemoide_en 	: std_logic := '0';
signal kb_type 			: std_logic := '0';
signal mcu_busy 			: std_logic := '1';
signal hw_btn           : std_logic_vector(1 downto 0) := "00"; -- hw buttons

-- HDD signals
signal ide_do_bus 		: std_logic_vector(7 downto 0);
signal ide_oe_n			: std_logic := '1';
signal ide_busy 			: std_logic := '0';

-- FDD signals
signal fdd_do_bus 		: std_logic_vector(7 downto 0);
signal fdd_oe_n 			: std_logic := '1';
signal fdd_busy 			: std_logic := '0';
signal fdd_mode 			: std_logic_vector(1 downto 0);

signal loa 					: std_logic_vector(7 downto 0);
signal hia					: std_logic_vector(15 downto 8);
signal io_rd				: std_logic := '0';

-- dot matrix
signal iowr : std_logic;
signal matrix_cmd: std_logic_vector(23 downto 0);
signal matrix_cmd_wr : std_logic := '0';

-- wait signal

component zxunoregs
port (
	clk             : in std_logic;
	rst_n           : in std_logic;
	a               : in std_logic_vector(15 downto 0);
	iorq_n          : in std_logic;
	rd_n            : in std_logic;
	wr_n            : in std_logic;
	din             : in std_logic_vector(7 downto 0);
	dout            : out std_logic_vector(7 downto 0);
	oe_n            : out std_logic;
	addr            : out std_logic_vector(7 downto 0);
	read_from_reg   : out std_logic;
	write_to_reg    : out std_logic;
	regaddr_changed : out std_logic);
end component;

component zxunouart
generic (
	UARTDATA        : std_logic_vector(7 downto 0) := x"C6";
	UARTSTAT        : std_logic_vector(7 downto 0) := x"C7"
);
port (
	clk_bus         : in std_logic;
	ds80            : in std_logic;
	enabled         : in std_logic;
	zxuno_addr      : in std_logic_vector(7 downto 0);
	zxuno_regrd     : in std_logic;
	zxuno_regwr     : in std_logic;
	din             : in std_logic_vector(7 downto 0);
	dout            : out std_logic_vector(7 downto 0);
	oe_n            : out std_logic;
	uart_tx         : out std_logic;
	uart_rx         : in std_logic;
	uart_rts        : out std_logic);
end component;

component uart 
port ( 
	clk_bus         : in std_logic;
	reset           : in std_logic;
	ds80            : in std_logic;
	enabled         : in std_logic;
	txdata          : in std_logic_vector(7 downto 0);
	txbegin         : in std_logic;
	txbusy          : out std_logic;
	rxdata          : out std_logic_vector(7 downto 0);
	rxrecv          : out std_logic;
	data_read       : in std_logic;
	rx              : in std_logic;
	tx              : out std_logic;
	rts             : out std_logic);
end component;

component opl2_top
port(
	 reset 			 : in std_logic;
    clk 				 : in std_logic;
	 ds80 			 : in std_logic;
    wr_n 			 : in std_logic;
	 cs_n 			 : in std_logic;
    din 				 : in std_logic_vector(7 downto 0);
    a 				 : in std_logic_vector(1 downto 0);
	 dout 			 : out std_logic_vector(7 downto 0);
    out_l 			 : out std_logic_vector(15 downto 0);
    out_r 			 : out std_logic_vector(15 downto 0)
);
end component;

begin

-- Clock generator
U1: entity work.clock
port map(
	CLK 				=> CLK_50MHZ,	
	ARESET 			=> areset,
	
	DS80 				=> ds80,
	
	CLK_BUS 			=> clk_bus, -- 28 / 24
	CLK_8 			=> clk_8,
	CLK_GS 			=> clk_gs, -- 28
	CLK_SDR  		=> clk_sdr, -- 84
	CLK_12   		=> clk_12,
	CLK_RGB  		=> clk_rgb,
	CLK_VGA			=> clk_vga,
	CLK_ADC			=> clk_adc,

	ENA_DIV2 		=> ena_div2, -- 14 / 12 p
	ENA_DIV4 		=> ena_div4, -- 7 / 6 p
	ENA_DIV8 		=> ena_div8, -- 3.5 / 3 p
	ENA_DIV16 		=> ena_div16, -- 1.75 / 1.5 p

	ENA_DIV2N 		=> ena_div2n, -- 14 / 12 n
	ENA_DIV4N 		=> ena_div4n, -- 7 / 6 n
	ENA_DIV8N 		=> ena_div8n, -- 3.5 / 3 n 
	ENA_DIV16N 		=> ena_div16n, -- 1.75 / 1.5 n
	
	ENA_CPU 			=> ena_cpu,
	ENA_CPU_N		=> ena_cpu_n,
	ENA_RGB 			=> ena_rgb,
	
	CE_14 			=> ce_14,
	CE_8 				=> ce_8,
	
	TURBO 			=> turbo_mode,
	WAIT_CPU 		=> cpu_wait
	
);

-- Zilog Z80A CPU
G_T80pa: if USE_T80s=0 generate
U2: entity work.T80pa
port map (
	RESET_n			=> cpu_reset_n,
	CLK				=> clk_bus,
	CEN_p				=> ena_cpu,
	CEN_n				=> ena_cpu_n,
	WAIT_n			=> cpu_wait_n,
	INT_n				=> cpu_int_n,
	NMI_n				=> cpu_nmi_n,
	BUSRQ_n			=> '1',
	M1_n				=> cpu_m1_n,
	MREQ_n			=> cpu_mreq_n,
	IORQ_n			=> cpu_iorq_n,
	RD_n				=> cpu_rd_n,
	WR_n				=> cpu_wr_n,
	RFSH_n			=> cpu_rfsh_n,
	HALT_n			=> open,
	BUSAK_n			=> open,
	OUT0				=> '1',
	A					=> cpu_a_bus,
	DI					=> cpu_di_bus,
	DO					=> cpu_do_bus
);
end generate;

G_T80s: if USE_T80s=1 generate
U2: entity work.T80s
port map (
	RESET_n			=> cpu_reset_n,
	CLK				=> clk_bus,
	CEN				=> ena_cpu,
	WAIT_n			=> cpu_wait_n,
	INT_n				=> cpu_int_n,
	NMI_n				=> cpu_nmi_n,
	BUSRQ_n			=> '1',
	M1_n				=> cpu_m1_n,
	MREQ_n			=> cpu_mreq_n,
	IORQ_n			=> cpu_iorq_n,
	RD_n				=> cpu_rd_n,
	WR_n				=> cpu_wr_n,
	RFSH_n			=> cpu_rfsh_n,
	HALT_n			=> open,
	BUSAK_n			=> open,
	OUT0				=> '1',
	A					=> cpu_a_bus,
	DI					=> cpu_di_bus,
	DO					=> cpu_do_bus
);
end generate;


-- memory manager
U3: entity work.memory 
port map ( 
	CLK_BUS 			=> clk_bus,
	CLK_SDR			=> clk_sdr,
	ARESET			=> areset,
	ENA_CPU 			=> ena_cpu,
	ENA_GS			=> ena_div2, -- 14

	-- cpu signals
	A 					=> cpu_a_bus,
	D 					=> cpu_do_bus,
	N_MREQ 			=> cpu_mreq_n,
	N_IORQ 			=> cpu_iorq_n,
	N_WR 				=> cpu_wr_n,
	N_RD 				=> cpu_rd_n,
	N_M1 				=> cpu_m1_n,
	
	-- gs signals
	GS_A				=> gs_mem_a,
	GS_D				=> gs_mem_di,
	GS_DO				=> gs_mem_do,
	GS_N_RD			=> gs_mem_rd_n,
	GS_N_WR			=> gs_mem_wr_n,
	GS_N_RFSH		=> gs_mem_rfsh_n,
	GS_WAIT_N 		=> gs_wait_n,
	GS_MREQ_N		=> gs_mem_mreq,
	
	-- loader signals
	loader_act 		=> loader_act,
	loader_ram_a 	=> loader_ram_a,
	loader_ram_do 	=> loader_ram_do,
	loader_ram_wr 	=> loader_ram_wr,

	-- sram phy
	MA 				=> MA,
	MD 				=> MD,
	N_MRD 			=> MRD_N,
	N_MWR 			=> MWR_N,
	
	-- sdram phy
	SDR_A				=> SDR_A,
	SDR_BA			=> SDR_BA,
	SDR_DQM			=> SDR_DQM,
	SDR_WE_N			=> SDR_WE_N,
	SDR_CAS_N		=> SDR_CAS_N,
	SDR_RAS_N		=> SDR_RAS_N,
	SDR_DQ			=> SDR_DQ,

	-- ram out to cpu
	DO 				=> ram_do_bus,
	N_OE 				=> ram_oe_n,	

	-- ram pages
	RAM_BANK 		=> port_7ffd_reg(2 downto 0),
	RAM_EXT 			=> port_dffd_reg(2 downto 0), -- seg A3 - seg A5

	-- TRDOS 
	TRDOS 			=> dos_rom,	

	-- video
	VA 				=> vid_a_bus,
	VID_PAGE 		=> port_7ffd_reg(3), -- seg A0 - seg A2
	VID_DO 			=> vid_do_bus,
	VID_RD 			=> vid_rd, 		-- read attribute or pixel	

	-- system siglans
	DS80 				=> ds80,
	CPM 				=> cpm,
	SCO 				=> sco,
	SCR 				=> scr,
	WOROM 			=> worom,

	-- rom
	ROM_BANK 		=> rom14,      -- 0 B128, 1 B48
	EXT_ROM_BANK   => ext_rom_bank_pq,
	
	-- contended memory signals
	COUNT_BLOCK		=> count_block,
	CONTENDED 		=> memory_contention,

	-- OCH: added to not contend in turbo mode
	TURBO_MODE 		=> turbo_mode,
	
	-- DIVMMC signals
   DIVMMC_EN		=> divmmc_en,
	AUTOMAP			=> automap,
	REG_E3		   => port_e3_reg
);

-- Video Spectrum/Pentagon
U4: entity work.video
port map (
	CLK_BUS 			=> clk_bus, 	-- 28 / 24
	CLK 				=> clk_rgb,		-- 7 / 12
	RESET 			=> reset,
	VMODE				=> vmode,
	
	BORDER 			=> port_xxfe_reg(7 downto 0),
	INTA 				=> cpu_inta_n,
	INT 				=> vid_int_n,
	pFF_CS			=> vid_pff_cs, -- port FF select
	ATTR_O 			=> vid_attr,  -- attribute register output

	A 					=> vid_a_bus,
	VID_RD 			=> vid_rd,
	DI 				=> vid_do_bus,
	
	CS7E				=> cs_xx7e,
	BUS_A 			=> hia,
	BUS_D 			=> cpu_do_bus,
	BUS_WR_N 		=> cpu_wr_n,
	GX0 				=> gx0,	
	VIDEO_R 			=> vid_rgb(8 downto 6),
	VIDEO_G 			=> vid_rgb(5 downto 3),
	VIDEO_B 			=> vid_rgb(2 downto 0),	
	HSYNC 			=> vid_hsync,
	VSYNC 			=> vid_vsync,
	BLANK 			=> vid_blank,
	COUNT_BLOCK 	=> count_block,
	ACTIVE			=> vid_active,
	LOCK 				=> vid_lock	
);

-- osd overlay (link v1): the OSD of kg_mcu and the icons in the raster of the core
G_OVERLAY1: if LINK = 1 generate
U5: entity work.overlay
port map (
	CLK_BUS			=> clk_bus,
	CLK 				=> clk_rgb,
	VMODE				=> vmode,
	RGB_I 			=> vid_rgb,
	RGB_O 			=> vid_rgb_osd,
	PIXEL_EN			=> vid_active,
	FRAME_SYNC		=> vid_lock,

	-- icons
	STATUS_FD		=> not(fdd_cs_n) and (not(cpu_rd_n) or not(cpu_wr_n)),
	STATUS_SD 		=> zc_spi_start and zc_wr_en,
	STATUS_CF 		=> hdd_active or sdc_active or hdf_led,
	
	OSD_COMMAND 	=> osd_command
);

end generate G_OVERLAY1;

-- link v2: no overlay here; the icons by kg_l2_osd_overlay in the top (their activity below)
G_OVERLAY2: if LINK = 2 generate
	vid_rgb_osd <= vid_rgb;
	ICON_ON <= (others => '0');
	ICON_ACT <= "00000" & (hdd_active or sdc_active or hdf_led) & (zc_spi_start and zc_wr_en) &
		(not(fdd_cs_n) and (not(cpu_rd_n) or not(cpu_wr_n)));
end generate G_OVERLAY2;

G_MCU1: if LINK = 1 generate
-- MCU (karabas-go-modules kg_mcu: the link fixes of nanomig, a chip select filter of 3 clocks)
U7: entity work.kg_mcu
generic map(
	BURST_MAX_MHZ	=> BURST_MAX_MHZ,
	CS_FILTER		=> 3,
	ENABLE_RTC		=> 1,
	ENABLE_UART		=> 1,
	ENABLE_MATRIX	=> 1,
	ENABLE_DEBUG	=> 0,
	ENABLE_IMG		=> 1,
	ENABLE_FILE		=> 0,
	-- ft and sd2 by mcu aren't supported by this core
	ENABLE_FT		=> 0,
	ENABLE_SD2		=> 0
)
port map(
	CLK 				=> clk_bus,
	N_RESET 			=> not areset,
	
	MCU_MOSI 		=> MCU_MOSI,
	MCU_MISO 		=> MCU_MISO,
	MCU_SCK 			=> MCU_SCK,
	MCU_SS 			=> MCU_CS_N,
	MCU_SPI_FT_SS 	=> MCU_IO(3),
	MCU_SPI_SD2_SS => MCU_IO(2),
	MCU_BURST_CS_N	=> MCU_BURST_CS_N,
	MCU_BURST_READY => MCU_BURST_READY,
	
	MS_X 				=> hid_ms_x,
	MS_Y 				=> hid_ms_y,
	MS_Z 				=> hid_ms_z,
	MS_B 				=> hid_ms_b,
	MS_UPD 			=> hid_ms_upd,
	
	KB_STATUS 		=> hid_kb_status,
	KB_DAT0 			=> hid_kb_dat0,
	KB_DAT1 			=> hid_kb_dat1,
	KB_DAT2 			=> hid_kb_dat2,
	KB_DAT3 			=> hid_kb_dat3,
	KB_DAT4 			=> hid_kb_dat4,
	KB_DAT5 			=> hid_kb_dat5,
	
	JOY_L 			=> joy_l,
	JOY_R 			=> joy_r,
	BTNS           => hw_btn,
	
	RTC_A 			=> rtc_a_mux,
	RTC_DI 			=> rtc_di_mux,
	RTC_DO 			=> mc146818_do_bus,
	RTC_CS 			=> '1',
	RTC_WR_N 		=> rtc_wr_n,
	
	UART_RX_DATA 	=> usb_uart_rx_data,
	UART_RX_IDX		=> usb_uart_rx_idx,
	UART_TX_DATA 	=> usb_uart_tx_data,
	UART_TX_WR 		=> usb_uart_tx_wr,
	UART_TX_MODE	=> '0',
	UART_DLM			=> x"00",
	UART_DLL			=> x"00",
	UART_DLM_WR		=> '0',
	UART_DLL_WR		=> '0',
	
	ROMLOADER_ACTIVE => loader_act,
	ROMLOAD_ADDR 	=> loader_ram_a,
	ROMLOAD_DATA 	=> loader_ram_do,
	ROMLOAD_WR 		=> loader_ram_wr,
	
	SOFTSW_COMMAND => softsw_command,	
	OSD_COMMAND 	=> osd_command,

	FT_MISO 			=> '1',
	SD2_MISO 		=> '1',

	-- dot matrix
	MATRIX_CMD_WR	=> matrix_cmd_wr,
	MATRIX_CMD		=> matrix_cmd,

	DEBUG_ADDR		=> x"0000",
	DEBUG_DATA		=> x"0000",
	IMG_MOUNTED 	=> mcu_img_mounted,
	IMG_SIZE 		=> mcu_img_size,
	IMG_DATA_WR 	=> mcu_img_data_wr,
	IMG_DATA_ADDR 	=> mcu_img_data_addr,
	IMG_DATA 		=> mcu_img_data,
	IMG_RESULT_WR 	=> mcu_img_result_wr,
	IMG_RESULT 		=> mcu_img_result,
	IMG_SUM 		=> mcu_img_sum,
	IMG_Q_WR 		=> mcu_img_q_wr,
	IMG_Q_DI 		=> mcu_img_q_di,
	IMG_Q_ACK 		=> mcu_img_q_ack,
	IMG_PHYS_WR 	=> mcu_img_phys_wr,
	IMG_PHYS 		=> mcu_img_phys,
	ESP_UART_RX_DATA => x"00",
	ESP_UART_RX_WR	=> '0',
	FLASHBOOT_START => '0',
	FLASHBOOT_COREID => "00000",
	
	PS2_COMMAND		=> x"0000",
	PS2_COMMAND_WR	=> '0',
	FDD_CHNG_REQ	=> '0',
	FDD_CHNG_DS		=> "00",
	PRN_DATA			=> x"00",
	PRN_WR			=> '0',

	DVI_ONLY			=> DVI_ONLY,
	
	BUSY 				=> mcu_busy
	
);

-- File mounter sector interface (karabas-go-modules img_sdc)
u_img_sdc: entity work.img_sdc
generic map(
	OUT_LATENCY => 3,
	TIMEOUT     => 5600000,
	RETRIES     => 3
)
port map (
	clk                => clk_bus,
	reset              => areset,

	img_mounted        => mcu_img_mounted,
	img_size           => mcu_img_size,
	img_data_wr        => mcu_img_data_wr,
	img_data_addr      => mcu_img_data_addr,
	img_data           => mcu_img_data,
	img_result_wr      => mcu_img_result_wr,
	img_result         => mcu_img_result,
	img_sum            => mcu_img_sum,
	img_q_wr           => mcu_img_q_wr,
	img_q_di           => mcu_img_q_di,
	img_q_ack          => mcu_img_q_ack,

	sdc_img_mounted    => sdc_img_mounted,
	sdc_img_size       => sdc_img_size,
	sdc_rd             => sdc_rd,
	sdc_wr             => sdc_wr,
	sdc_sector         => sdc_sector,
	sdc_busy           => sdc_busy,
	sdc_done           => sdc_done,
	sdc_error          => sdc_error,
	sdc_slot           => sdc_slot,
	sdc_byte_in_strobe => sdc_byte_in_strobe,
	sdc_byte_addr      => sdc_byte_addr,
	sdc_byte_in_data   => sdc_byte_in_data,
	sdc_byte_out_data  => sdc_byte_out_data,

	active             => sdc_active
);
-- the outputs of link v2
MCU_INT <= '0';
OSD_WR <= '0'; OSD_WADDR <= (others => '0'); OSD_WDATA <= (others => '0'); OSD_EN <= '0';
OSD_FG <= (others => '0'); OSD_BG <= (others => '0'); OSD_ALPHA <= "00"; OSD_PX <= (others => '0');
OSD_PY <= (others => '0'); OSD_PW <= (others => '0'); OSD_PH <= (others => '0'); OSD_PLACE <= "00";
OSD_ZOOM <= '0';
ICON_ON <= (others => '0');
ICON_ACT <= (others => '0');
end generate G_MCU1;

-- link v2: kg_mcu2 (HID, RTC, PORT 0 the USB serial port, AUX the dot matrix, the ROMs, the file
-- mounter of the hard disks, the bitmap OSD); the switches are its SW registers
G_MCU2: if LINK = 2 generate
	signal kbd : std_logic_vector(55 downto 0);
	signal joy_l16, joy_r16 : std_logic_vector(15 downto 0);
	signal btns : std_logic_vector(5 downto 0);
	signal ms_z8, ms_b8 : std_logic_vector(7 downto 0);
	signal ms_wr, ms_upd : std_logic := '0';
	signal ld_kind : std_logic_vector(1 downto 0);
	signal ld_active, ld_wr : std_logic;
	signal ld_addr : std_logic_vector(31 downto 0);
	signal ld_data : std_logic_vector(7 downto 0);
	signal port_out_data : std_logic_vector(31 downto 0);
	signal port_out_wr : std_logic_vector(3 downto 0);
	signal uart_idx : std_logic_vector(7 downto 0) := (others => '0');
	signal uart_data : std_logic_vector(7 downto 0) := (others => '0');
	signal port_in_data : std_logic_vector(31 downto 0);
	signal port_in_wr : std_logic_vector(3 downto 0);
	signal port_cfg : std_logic_vector(127 downto 0) := (others => '0');
begin
	port_in_data <= x"000000" & usb_uart_tx_data;
	port_in_wr <= "000" & usb_uart_tx_wr;

	U7: entity work.kg_mcu2
	generic map(
		CAPS => x"0000",
		SW_N => 21,
		CS_FILTER => 3,
		ENABLE_OSD => 1,
		ENABLE_IMG => 1,
		IMG_OUT_LATENCY => 3,
		ENABLE_PORTS => "0001",
		ENABLE_RTC => 1,
		RTC_FIFO_AW => 6,	-- the BIOS writes the date / the CMOS in a burst, the mcu takes up to 5 ms a cell
		RTC_WR_EDGE => 1,	-- rtc_wr_n lasts the whole IO write of the CPU
		ENABLE_AUX => 1,
		ENABLE_FT => 0,
		ENABLE_SD2 => 0
	)
	port map(
		CLK => clk_bus,
		N_RESET => not areset,
		MCU_SCK => MCU_SCK,
		MCU_MOSI => MCU_MOSI,
		MCU_MISO => MCU_MISO,
		MCU_SS => MCU_CS_N,
		MCU_INT => MCU_INT,
		MCU_SPI_FT_SS => '1',
		MCU_SPI_SD2_SS => '1',

		SW => softsw_regs,
		SW_WR => open, SW_INDEX => open, SW_VALUE => open,
		HW_ID => open,
		DVI_ONLY => DVI_ONLY,
		CORE_BUILD => open, FW_BUILD => open,
		BUSY => mcu_busy,
		BTNS => btns,
		RELOAD_REQ => '0',
		RELOAD_CORE => x"00",

		KBD => kbd, KBD_WR => open,
		PS2_CODE => open, PS2_KIND => open, PS2_WR => open,
		MS_X => hid_ms_x, MS_Y => hid_ms_y, MS_Z => ms_z8, MS_B => ms_b8, MS_WR => ms_wr,
		JOY_L => joy_l16, JOY_R => joy_r16, JOY_WR => open,
		PS2_CMD => x"0000", PS2_CMD_WR => '0',

		LD_KIND => ld_kind, LD_SLOT => open, LD_SIZE => open, LD_EXT => open, LD_START => open,
		LD_ACTIVE => ld_active, LD_END => open, LD_ADDR => ld_addr, LD_DATA => ld_data,
		LD_WR => ld_wr, LD_READY => '1',

		OSD_WR => OSD_WR, OSD_WADDR => OSD_WADDR, OSD_WDATA => OSD_WDATA, OSD_EN => OSD_EN,
		OSD_FG => OSD_FG, OSD_BG => OSD_BG, OSD_ALPHA => OSD_ALPHA, OSD_PX => OSD_PX,
		OSD_PY => OSD_PY, OSD_PW => OSD_PW, OSD_PH => OSD_PH, OSD_PLACE => OSD_PLACE,
		OSD_ZOOM => OSD_ZOOM,

		SDC_IMG_MOUNTED => sdc_img_mounted, SDC_IMG_SIZE => sdc_img_size,
		SDC_RD => sdc_rd, SDC_WR => sdc_wr, SDC_SECTOR => sdc_sector,
		SDC_BUSY => sdc_busy, SDC_DONE => sdc_done, SDC_ERROR => sdc_error, SDC_SLOT => sdc_slot,
		SDC_BYTE_IN_STROBE => sdc_byte_in_strobe, SDC_BYTE_ADDR => sdc_byte_addr,
		SDC_BYTE_IN_DATA => sdc_byte_in_data, SDC_BYTE_OUT_DATA => sdc_byte_out_data,
		IMG_WP => open, IMG_PHYS_WR => open, IMG_PHYS => open, IMG_FLUSH => open,
		FDD_CHNG_WR => open, FDD_CHNG => open, FDD_CHNG_REQ => '0', FDD_CHNG_DS => "00",
		IMG_ACTIVE => sdc_active,
		BK_MOUNT => '0', BK_FLUSHED => '0', BK_SLOT => "000", BK_SIZE => x"00000000",   -- no kg_bk_ram here
		BK_KIND => x"00", BK_RESULT => x"00",

		PORT_OUT_DATA => port_out_data, PORT_OUT_WR => port_out_wr, PORT_OUT_READY => "1111",
		PORT_IN_DATA => port_in_data, PORT_IN_WR => port_in_wr,
		PORT_IN_FULL => open, PORT_CFG => port_cfg, PORT_STAT => open, PORT_STAT_WR => open,

		RTC_A => rtc_a_mux,
		RTC_DI => rtc_di_mux,
		RTC_CS => '1',
		RTC_WR_N => rtc_wr_n,
		MATRIX_CMD => matrix_cmd,
		MATRIX_CMD_WR => matrix_cmd_wr,
		DEBUG_ADDR => x"0000",
		DEBUG_DATA => x"0000",
		RTC_DO => mc146818_do_bus,

		-- no RPC, no IDE of the MiST scheme here
		RPC_A => "00000000000", RPC_WE => '0', RPC_WD => x"00", RPC_RD => open,
		HDD_CE => '0', HDD_CMD_REQ => '0', HDD_DAT_REQ => '0', HDD_CDDA_REQ => '0', HDD_DATA_IN => x"0000",
		HDD_ADDR => open, HDD_DATA_OUT => open, HDD_WR => open, HDD_STATUS_WR => open, HDD_DATA_WR => open,
		HDD_DATA_RD => open, HDD_CDDA_WR => open,

		FT_SPI_ON => open, FT_VGA_ON => open, FT_RESET => open, FT_SCK => open, FT_MOSI => open,
		FT_MISO => '1', FT_CS_N => open,
		SD2_SCK => open, SD2_MOSI => open, SD2_MISO => '1', SD2_CS_N => open
	);
	MCU_BURST_READY <= '0';

	hid_kb_status <= kbd(7 downto 0);
	hid_kb_dat0 <= kbd(15 downto 8);
	hid_kb_dat1 <= kbd(23 downto 16);
	hid_kb_dat2 <= kbd(31 downto 24);
	hid_kb_dat3 <= kbd(39 downto 32);
	hid_kb_dat4 <= kbd(47 downto 40);
	hid_kb_dat5 <= kbd(55 downto 48);
	joy_l <= joy_l16(12 downto 0);
	joy_r <= joy_r16(12 downto 0);
	hw_btn <= btns(1 downto 0);
	hid_ms_z <= ms_z8(3 downto 0);
	hid_ms_b <= ms_b8(2 downto 0);
	hid_ms_upd <= ms_upd;

	-- the ROMs of the core file (LD kind 0)
	loader_act <= ld_active when ld_kind = "00" else '0';
	loader_ram_wr <= ld_wr when ld_kind = "00" else '0';
	loader_ram_a <= ld_addr;
	loader_ram_do <= ld_data;

	process (clk_bus)
	begin
		if rising_edge(clk_bus) then
			-- the mouse of v1: a toggle per report
			if ms_wr = '1' then
				ms_upd <= not ms_upd;
			end if;
			-- the USB serial port of v1 (zifi_usb): a byte and a counter that changes with it
			if port_out_wr(0) = '1' then
				uart_data <= port_out_data(7 downto 0);
				uart_idx <= uart_idx + 1;
			end if;
		end if;
	end process;
	usb_uart_rx_data <= uart_data;
	usb_uart_rx_idx <= uart_idx;
end generate G_MCU2;

-- HDF ATA device 0 and 1 (slots 4 and 5)
hdf_own <= '1' when sdc_slot(2 downto 1) = "10" else '0';
sdc_rd <= "00" & hdf_rd & "0000";
sdc_wr <= "00" & hdf_wr & "0000";
sdc_sector <= hdf_sector;
sdc_byte_out_data <= hdf_out_data;

dev0_en <= '1' when sw_hdd = '1' else '0';
cf_sel  <= '1' when sw_hdd = '0' else '0';

hdf_sdc_busy <= sdc_busy and hdf_own;
hdf_sdc_done <= sdc_done and hdf_own;
hdf_sdc_byte_in_strobe <= sdc_byte_in_strobe and hdf_own;
ata_rst <= not ide_reset_n;

u_hdf_ata: entity work.hdf_ata
generic map (
	ENABLE_RDB => 0   -- not an Amiga: no RDB in sector 0, the default geometry (area)
)
port map (
	clk                => clk_bus,
	reset              => areset,
	ata_reset          => ata_rst,
	dev0_en            => dev0_en,
	dev                => hdf_dev,
	dev1_here          => hdf_dev1_here,

	a                  => ide_a,
	cs_n               => ide_cs_n,
	rd_n               => ide_rd_n,
	wr_n               => ide_wr_n,
	din                => ide_d,
	dout               => hdf_dout,

	img_mounted        => sdc_img_mounted(5 downto 4),
	img_size           => sdc_img_size,
	sdc_rd             => hdf_rd,
	sdc_wr             => hdf_wr,
	sdc_sector         => hdf_sector,
	sdc_busy           => hdf_sdc_busy,
	sdc_done           => hdf_sdc_done,
	sdc_error          => sdc_error,
	sdc_byte_in_strobe => hdf_sdc_byte_in_strobe,
	sdc_byte_addr      => sdc_byte_addr,
	sdc_byte_in_data   => sdc_byte_in_data,
	sdc_byte_out_data  => hdf_out_data,

	led                => hdf_led
);

-- USB HID parser / transformer to 8x5 matrix + joy mapper on keyboard
U8: entity work.hid_parser
generic map(
	NUM_KEYS 		=> NUM_KEYS,
	ALLOW_KEYCODE  => false
)
port map (
	CLK 				=> clk_bus,
	RESET 			=> areset,	

	-- hid keyboard input
	KB_STATUS 		=> hid_kb_status,
	KB_DAT0 			=> hid_kb_dat0,
	KB_DAT1 			=> hid_kb_dat1,
	KB_DAT2 			=> hid_kb_dat2,
	KB_DAT3 			=> hid_kb_dat3,
	KB_DAT4 			=> hid_kb_dat4,
	KB_DAT5 			=> hid_kb_dat5,	

	-- joy inputs
	JOY_TYPE_L 		=> kb_joy_type_l(2 downto 0),
	JOY_TYPE_R 		=> kb_joy_type_r(2 downto 0),
	JOY_L 			=> joy_l,
	JOY_R 			=> joy_r,
	
	-- cpu a
	A 					=> hia,	
	
	-- keyboard type Profi XT = '0' / Spectrum = '1'
	KB_TYPE 			=> kb_type,
	
	-- outputs
	JOY_DO 			=> joy_bus,
	KB_DO 			=> kb_do_bus,
	KEYCODE 			=> kb_keycode
);

G_SOFTSW1: if LINK = 1 generate
-- Soft switches from MCU: register n = OSD item n of core.json (Go) / core_mini.json, core_minig.json
U9: entity work.kg_soft_switches
generic map(
	N 					=> 21
)
port map (
	clk 				=> clk_bus,
	command 			=> softsw_command,
	regs 				=> softsw_regs,
	upd 				=> open
);
end generate G_SOFTSW1;

kb_psg_type <= '1' when softsw_regs(2*8+2 downto 2*8) >= "011" else '0';

with softsw_regs(2*8+2 downto 2*8) select kb_psg_mix <=
	"00" when "000" | "011", -- ABC
	"01" when "001" | "100", -- ACB
	"10" when others;        -- Mono

G_SOFTSW_GO: if SOFTSW_LAYOUT = 0 generate
	kb_rom_bank 	<= softsw_regs(0*8+1 downto 0*8);
	kb_covox 		<= softsw_regs(1*8);
	kb_vsync 		<= softsw_regs(3*8);
	kb_turbo 		<= softsw_regs(4*8+1 downto 4*8);
	kb_swap_fdd 	<= '0';
	kb_joy_type_l 	<= softsw_regs(5*8+2 downto 5*8);
	kb_joy_type_r 	<= softsw_regs(6*8+2 downto 6*8);
	kb_divmmc_en 	<= softsw_regs(7*8);
	sw_hdd 			<= softsw_regs(8*8);
	-- item 9 is HDF0 file slot
	kb_type 		<= softsw_regs(10*8);
	kb_pause 		<= softsw_regs(11*8);
	kb_gs_reset 	<= softsw_regs(12*8);
	kb_nmi 			<= softsw_regs(13*8);
	kb_reset 		<= softsw_regs(14*8);
	kb_screen_mode <= "00";
end generate;

G_SOFTSW_MINI: if SOFTSW_LAYOUT = 1 generate
	kb_rom_bank 	<= softsw_regs(0*8+1 downto 0*8);
	kb_covox 		<= softsw_regs(1*8);
	kb_vsync 		<= '0';
	kb_turbo 		<= softsw_regs(3*8+1 downto 3*8);
	kb_swap_fdd 	<= '0';
	kb_joy_type_l 	<= softsw_regs(4*8+2 downto 4*8);
	kb_joy_type_r 	<= softsw_regs(5*8+2 downto 5*8);
	kb_screen_mode <= softsw_regs(6*8+1 downto 6*8);
	kb_divmmc_en 	<= softsw_regs(7*8);
	sw_hdd 			<= softsw_regs(8*8);
	-- item 9 is HDF0 file slot
	kb_type 		<= softsw_regs(10*8);
	kb_pause 		<= softsw_regs(11*8);
	kb_gs_reset 	<= softsw_regs(12*8);
	kb_nmi 			<= softsw_regs(13*8);
	kb_reset 		<= softsw_regs(14*8);
end generate;

kb_video <= '0';

-- USB HID mouse transformer to absolute coords
U10: entity work.kg_cursor
generic map(
	Z_W 				=> 4,
	Z_NEG 			=> 0,
	Z_ACC 			=> 1
)
port map(
	clk 				=> clk_bus,
	
	-- inputs from usb hid mouse
	ms_x 				=> hid_ms_x,
	ms_y 				=> hid_ms_y,
	ms_z 				=> hid_ms_z,
	ms_b 				=> hid_ms_b,
	ms_upd 			=> hid_ms_upd,
	
	-- output delta
	x 					=> ms_x,
	y 					=> ms_y,
	z 					=> ms_z,
	b 					=> ms_b
	
);

ms_present <= '1';

-- TurboSound
U12: entity work.turbosound
port map (
	RESET 			=> reset,
	CLK 				=> clk_bus,
	CE					=> ena_div8, -- 3.5
	BDIR 				=> ts_bdir,
	BC 				=> ts_bc1,
	DI					=> cpu_do_bus,
	DO 				=> ts_do_bus,
	AY_MODE 			=> kb_psg_type,
	
	SSG0_AUDIO_A	=> ssg_cn0_a,
	SSG0_AUDIO_B	=> ssg_cn0_b,
	SSG0_AUDIO_C	=> ssg_cn0_c,
	
	SSG1_AUDIO_A	=> ssg_cn1_a,
	SSG1_AUDIO_B	=> ssg_cn1_b,
	SSG1_AUDIO_C	=> ssg_cn1_c,
	
	SSG0_AUDIO_FM  => ssg_cn0_fm,
	SSG1_AUDIO_FM  => ssg_cn1_fm,
	SSG_FM_ENA     => ssg_fm_ena,
	MIDI_TX        => MIDI_TX
);

ts_bdir	<= '1' when (cpu_m1_n = '1' and cpu_iorq_n = '0' and cpu_wr_n = '0' and hia(15) = '1' and loa(1) = '0') else '0';
ts_bc1	<= '1' when (cpu_m1_n = '1' and cpu_iorq_n = '0' and hia(15 downto 14) = "11" and loa(1) = '0') else '0';

-- Covox / Soundrive
U13: entity work.covox
port map (
	I_RESET			=> reset,
	I_CLK				=> clk_bus,
	I_CS				=> kb_covox,
	I_WR_N			=> cpu_wr_n,
	I_ADDR			=> loa,
	I_DATA			=> cpu_do_bus,
	I_IORQ_N			=> cpu_iorq_n,
	I_DOS				=> dos_act,
	I_CPM 			=> cpm,
	I_ROM14 			=> rom14,
	O_A				=> covox_a,
	O_B				=> covox_b,
	O_C				=> covox_c,
	O_D				=> covox_d,
	O_FB 				=> covox_fb
);

-- SAA1099 sound generator
G_SAA1099: if ENABLE_SAA=1 generate
U14: entity work.saa1099
port map(
	clk				=> clk_bus,
	ena				=> ce_8, -- 8 MHz
	rst_n				=> not reset,
	cs_n				=> '0',
	a0					=> hia(8),		-- 0=data, 1=address
	wr_n				=> saa_wr_n,
	din				=> cpu_do_bus,
	out_l				=> saa_out_l,
	out_r				=> saa_out_r
);
end generate;
	
-- Serial mouse emulation
G_SERIAL_MOUSE: if ENABLE_SERIAL_MOUSE=1 generate
U15: entity work.serial_mouse
port map(
	CLK 				=> clk_bus,
	CLKEN 			=> ena_cpu,
	N_RESET 			=> not(reset),
	A 					=> cpu_a_bus,
	DI					=> cpu_do_bus,
	WR_N 				=> cpu_wr_n,
	RD_N 				=> cpu_rd_n,
	IORQ_N 			=> cpu_iorq_n,
	M1_N 				=> cpu_m1_n,
	DS80				=> ds80,
	CPM 				=> cpm,
	DOS 				=> dos_act,
	ROM14 			=> rom14,
	
	MS_X 				=> ms_x,
	MS_Y				=> ms_y,
	MS_BTNS 			=> ms_b,
	MS_PRESET 		=> ms_present,
	MS_EVENT 		=> hid_ms_upd,
	
	DO 				=> serial_ms_do_bus,
	INT_N 			=> serial_ms_int_n,
	OE_N 				=> serial_ms_oe_n
);
end generate;

G_NO_SERIAL_MOUSE: if ENABLE_SERIAL_MOUSE=0 generate
	serial_ms_oe_n <= '1';
	serial_ms_int_n <= '1';
end generate;

-- ZXUNO UART
U16: zxunoregs 
port map(
	clk            => clk_bus,
	rst_n          => not(reset),
	a              => cpu_a_bus,
	iorq_n         => cpu_iorq_n,
	rd_n           => cpu_rd_n,
	wr_n           => cpu_wr_n,
	din            => cpu_do_bus,
	dout           => zxuno_addr_to_cpu,
	oe_n           => zxuno_addr_oe_n,
	addr           => zxuno_addr,
	read_from_reg  => zxuno_regrd,
	write_to_reg   => zxuno_regwr,
	regaddr_changed=> zxuno_regaddr_changed
);

U17: zxunouart 
port map(
	clk_bus        => clk_bus,
	ds80           => ds80,
	enabled        => not zifi_api_enabled,
	zxuno_addr     => zxuno_addr,
	zxuno_regrd    => zxuno_regrd,
	zxuno_regwr    => zxuno_regwr,
	din            => cpu_do_bus,
	dout           => zxuno_uart_do_bus,
	oe_n           => zxuno_uart_oe_n,
	uart_tx        => zxuno_uart_tx,
	uart_rx        => UART_RX,
	uart_rts       => zxuno_uart_cts
);

-- ZIFI for ESP8266 and USB UART
U18: entity work.zifi 
port map (
	CLK    			=> clk_bus,
	ENA_CPU			=> ena_cpu,
	RESET  			=> reset,
	DS80   			=> DS80,

	A      			=> cpu_a_bus,
	DI     			=> cpu_do_bus,
	DO     			=> zifi_do_bus,
	IORQ_N 			=> cpu_iorq_n,
	RD_N   			=> cpu_rd_n,
	WR_N   			=> cpu_wr_n,
	ZIFI_OE_N 		=> zifi_oe_n,

	CPU_WAIT 		=> cpu_wait_zifi_usb,
	
	ENABLED 		=> zifi_api_enabled,

	UART_RX   		=> UART_RX,
	UART_TX   		=> zifi_uart_tx,
	UART_CTS  		=> zifi_uart_cts,
	
	USB_UART_RX_DATA => usb_uart_rx_data,
	USB_UART_RX_IDX  => usb_uart_rx_idx,
	USB_UART_TX_DATA => usb_uart_tx_data,
	USB_UART_TX_WR   => usb_uart_tx_wr
);

UART_TX <= zifi_uart_tx when zifi_api_enabled = '1' else zxuno_uart_tx;
UART_CTS <= zifi_uart_cts when zifi_api_enabled = '1' else zxuno_uart_cts;

-- IDE controller
U19: entity work.ide_controller
port map(
	CLK 				=> clk_bus,
	RESET 			=> reset,
	
	PROFIDE_EN 		=> '1',
	NEMOIDE_EN 		=> nemoide_en,

	A 					=> cpu_a_bus,
	DI 				=> cpu_do_bus,
	IORQ_N 			=> cpu_iorq_n,
	MREQ_N 			=> cpu_mreq_n,
	M1_N 				=> cpu_m1_n,
	RD_N 				=> cpu_rd_n,
	WR_N 				=> cpu_wr_n,
	
	CPM				=> cpm,
	ROM14				=> rom14,
	DOS				=> dos_act,
	HDD_OFF			=> hdd_off,

	DO 				=> ide_do_bus,
	ACTIVE			=> hdd_active,
	OE_N 				=> ide_oe_n,

	IDE_A 			=> ide_a,
	IDE_D 			=> ide_d,
	IDE_CS_N 		=> ide_cs_n,
	IDE_RD_N 		=> ide_rd_n,
	IDE_WR_N 		=> ide_wr_n,
	IDE_RESET_N 	=> ide_reset_n,
	IDE_BUSY 		=> ide_busy
);

-- IDE bus: the CF card (device 0 with HDD = CF card) and hdf_ata
U_IDE_MUX: entity work.ide_mux
port map(
	CLK 				=> clk_bus,
	CF 				=> cf_sel,
	HDF_DEV 			=> hdf_dev,
	HDF_DOUT 		=> hdf_dout,

	IDE_A 			=> ide_a,
	IDE_D 			=> ide_d,
	IDE_CS_N 		=> ide_cs_n,
	IDE_RD_N 		=> ide_rd_n,
	IDE_WR_N 		=> ide_wr_n,
	IDE_RESET_N 	=> ide_reset_n,

	WA 				=> WA,
	WD 				=> WD,
	WCS_N 			=> WCS_N,
	WRD_N 			=> WRD_N,
	WWR_N 			=> WWR_N,
	WRESET_N 		=> WRESET_N
);

-- FDD controller
G_FDD: if ENABLE_FDD=1 generate
U20: entity work.hrdy_fdc
port map(
	clk 				=> clk_bus,
	ds80 				=> ds80,
	reset 			=> reset,
	ena_cpu 			=> ena_cpu,

	a 					=> cpu_a_bus,
	d 					=> cpu_do_bus,
	wr_n 				=> cpu_wr_n,
	rd_n 				=> cpu_rd_n,
	iorq_n 			=> cpu_iorq_n,

	cs_n 				=> fdd_cs_n,
	csff_n 			=> fdd_cs_pff_n,

	oe_n 				=> fdd_oe_n,
	dout 				=> fdd_do_bus,
	busy 				=> fdd_busy,
	
	FDC_SIDE1 		=> FDC_SIDE_N,
	FDC_RDATA 		=> FDC_RDATA,
	FDC_WPRT 		=> FDC_WPRT,
	FDC_TR00 		=> FDC_TR00,
	FDC_INDEX 		=> FDC_INDEX,
	FDC_WG 			=> FDC_WGATE,
	FDC_WR_DATA 	=> FDC_WDATA,
	FDC_STEP 		=> FDC_STEP,
	FDC_DIR 			=> FDC_DIR,
	FDC_MOTOR 		=> FDC_MOTOR,
	FDC_DS 			=> FDC_DRIVE
);
end generate G_FDD;

G_NOFDD: if ENABLE_FDD=0 generate
	FDC_DRIVE      <= "ZZ";
	FDC_MOTOR      <= 'Z';
	FDC_DIR        <= 'Z';
	FDC_STEP       <= 'Z';
	FDC_WDATA      <= 'Z';
	FDC_WGATE      <= 'Z';
	FDC_SIDE_N     <= 'Z';
	fdd_oe_n       <= '1';
	fdd_busy       <= '0';
end generate G_NOFDD;

-- Audio mixer
U21: entity work.audio_mixer
port map(
	clk 				=> clk_bus,

	mute 				=> loader_act or kb_pause or sound_off,
	mode 				=> kb_psg_mix,

	speaker 			=> speaker,
	tape_in 			=> TAPE_IN,
	tape_mon 		=> tape_mon_sample,

	ssg0_a 			=> ssg_cn0_a,
	ssg0_b 			=> ssg_cn0_b,
	ssg0_c 			=> ssg_cn0_c,

	ssg1_a 			=> ssg_cn1_a,
	ssg1_b 			=> ssg_cn1_b,
	ssg1_c 			=> ssg_cn1_c,

	covox_a 			=> covox_a,
	covox_b 			=> covox_b,
	covox_c 			=> covox_c,
	covox_d 			=> covox_d,
	covox_fb 		=> covox_fb,
	
	saa_l 			=> saa_out_l,
	saa_r 			=> saa_out_r,
	
	gs_l 				=> gs_l,
	gs_r 				=> gs_r,
	
	fm_l 				=> ssg_cn0_fm,
	fm_r 				=> ssg_cn1_fm,
	fm_ena 			=> ssg_fm_ena,
	
	adc_l				=> adc_l(23 downto 8),
	adc_r				=> adc_r(23 downto 8),
	
	esp_l				=> esp_l,
	esp_r				=> esp_r,
	
	opl3_l			=> opl3_l,
	opl3_r			=> opl3_r,
	
	audio_l 			=> audio_mix_l,
	audio_r 			=> audio_mix_r
);

-- General Sound
-- It runs on clk_gs, 28 MHz in both video modes, so its memory (the SDRAM on clk_sdr, 84 MHz) is always at 1:3.
-- On clk_bus it was 24 MHz in the DS80 mode, 3.5 periods of clk_sdr, and its SDRAM accesses failed timing there.
-- The host does not access it in the DS80 mode (gs.v, gs_access), where clk_bus and clk_gs differ.
G_GS: if ENABLE_GS=1 generate

-- reset: set at once, released on clk_gs
gs_reset_a <= areset or kb_gs_reset or loader_act or mcu_busy;
process (clk_gs, gs_reset_a)
begin
	if gs_reset_a = '1' then
		gs_reset_s <= "11";
	elsif rising_edge(clk_gs) then
		gs_reset_s <= gs_reset_s(0) & '0';
	end if;
end process;

U22: entity work.gs_top
port map(
	clk_bus 			=> clk_gs, -- 28
	ce 				=> 	'1',--ena_div2, -- 14 n
	ds80				=> ds80,

	reset 			=> gs_reset_s(1),
	areset 			=> areset,
	
	a 					=> cpu_a_bus,
	di 				=> cpu_do_bus,
	mreq_n 			=> cpu_mreq_n,
	iorq_n 			=> cpu_iorq_n,
	m1_n 				=> cpu_m1_n,
	rd_n 				=> cpu_rd_n,
	wr_n 				=> cpu_wr_n,
	
	oe 				=> gs_oe,
	do_bus 			=> gs_do_bus,

	ram_a				=> gs_mem_a,
	ram_di			=> gs_mem_di,
	ram_do			=> gs_mem_do,
	ram_rd_n			=> gs_mem_rd_n,
	ram_wr_n			=> gs_mem_wr_n,
	ram_rfsh_n  	=> gs_mem_rfsh_n,
	ram_mreq		=> gs_mem_mreq,
	gs_wait         => gs_wait_n,
	
	out_l 			=> gs_out_l,
	out_r 			=> gs_out_r
	
);

-- the output to clk_bus: taken when two samples in a row are equal (it changes at most once in a sample period
-- of the GS, so a sample taken while it changes is never passed on)
process (clk_bus)
begin
	if rising_edge(clk_bus) then
		gs_out_s1 <= gs_out_l & gs_out_r;
		gs_out_s2 <= gs_out_s1;
		if gs_out_s1 = gs_out_s2 then
			gs_l <= gs_out_s2(29 downto 15);
			gs_r <= gs_out_s2(14 downto 0);
		end if;
	end if;
end process;

gs_access <= '1' when ENABLE_GS = 1 and
                      ds80 = '0' and
                      cpu_m1_n = '1' and
                      cpu_iorq_n = '0' and
                      (cpu_rd_n = '0' or cpu_wr_n = '0') and
                      (cpu_a_bus(7 downto 0) = x"B3" or
                       cpu_a_bus(7 downto 0) = x"BB")
             else '0';

process(clk_bus, reset)
begin
    if reset = '1' then
        gs_access_prev <= '0';
        cpu_wait_gs_io <= '0';
    elsif rising_edge(clk_bus) then
        gs_access_prev <= gs_access;
        cpu_wait_gs_io <= gs_access and not gs_access_prev;
    end if;
end process;


end generate G_GS;

G_NOGS: if ENABLE_GS=0 generate
	gs_oe          <= '0';
	gs_mem_rd_n    <= '1';
	gs_mem_wr_n    <= '1';
	gs_mem_rfsh_n  <= '1';
	gs_mem_mreq	   <= '1';
	cpu_wait_gs_io 	<= '0';
end generate G_NOGS;

-- OPL3

G_OPL3: if ENABLE_OPL3=1 generate
U23: entity work.opl2_top
port map(
	clk 				=> clk_bus, -- 28/24
	ds80				=> ds80,
	reset 			=> reset or loader_act or mcu_busy,
	
	a 					=> cpu_a_bus(1 downto 0),
	din 				=> cpu_do_bus,
	cs_n 				=> opl3_cs_n,
	wr_n 				=> cpu_wr_n,
	dout 				=> opl3_do_bus,

	out_l 			=> opl3_l,
	out_r 			=> opl3_r
	
);
opl3_port_cs <= '1' when loa(7 downto 2) = "110001" and cpm = '0' and dos_act = '0' else '0'; -- #C4 + #C5 + #C6 + #C7
opl3_cs_n <= '0' when cpu_m1_n = '1' and cpu_iorq_n = '0' and opl3_port_cs = '1' else '1';

end generate G_OPL3;

G_NOOPL3: if ENABLE_OPL3=0 generate
	opl3_port_cs <= '0';
	opl3_cs_n <= '1';
	opl3_l <= x"0000";
	opl3_r <= x"0000";
	opl3_do_bus <= x"FF";
end generate G_NOOPL3;

-------------------------------------------------------------------------------
-- Global signals

reset <= areset or kb_reset or hw_btn(0) or loader_act or mcu_busy or rom_bank_reset; -- hot reset

hia <= cpu_a_bus(15 downto 8); -- high cpu address
loa <= cpu_a_bus(7 downto 0);  -- low cpu address
io_rd <= '1' when cpu_iorq_n = '0' and cpu_rd_n = '0' and cpu_m1_n = '1' else '0';

-- CPU reset
process (clk_bus)
begin
	if rising_edge(clk_bus) then 
		cpu_reset_n <= not(reset); 
	end if;
end process;

-- int ack signal
cpu_inta_n <= cpu_iorq_n or cpu_m1_n;	-- INTA

-- int signal
-- The frame INT of the video is as long as on the 3.5 MHz machine (32 T at 3.5 MHz, 9 us) in every turbo mode and
-- ends early at the INT acknowledge cycle: with the CPU at 28 MHz an INT of 32 of its T states (1.1 us) was
-- shorter than an instruction with the SRAM wait states and the CPU missed it, while a 9 us INT without the
-- acknowledge would be taken twice by a short interrupt routine. At 3.5 MHz the acknowledge comes too late to
-- change anything (19 T of the acknowledge + EI + RET > 32 T).
process (clk_bus)
begin
	if rising_edge(clk_bus) then
		if vid_int_n = '1' then
			vid_int_ack <= '0';
		elsif cpu_inta_n = '0' then
			vid_int_ack <= '1';
		end if;
	end if;
end process;
cpu_int_n <= (vid_int_n or vid_int_ack) and serial_ms_int_n;

-- nmi signal
cpu_nmi_n <= mapcond when (kb_nmi = '1' or hw_btn(1) = '1') and divmmc_en = '1' else 
	'0' when divmmc_en = '0' and (kb_nmi = '1' or hw_btn(1) = '1') and ((cpu_m1_n = '0' and cpu_mreq_n = '0' and hia(15 downto 14) /= "00") or DS80 = '1') else 
	'1';

-- wait always disabled
-- actual wait signal is controlled by ena_cpu
cpu_wait <= '0';

-- cpu wait condition
cpu_wait_n <= '0' when zc_busy = '1' or 
							cpu_wait_zifi_usb = '1' or
							cpu_wait_gs_io = '1' or
							ide_busy = '1' or 
							fdd_busy = '1' or 
							kb_pause = '1' or  
							(kb_screen_mode = "01" and memory_contention = '1' and automap = '0' and DS80 = '0')
							else '1';

-------------------------------------------------------------------------------
-- SD Card

SD_CS_N	<= zc_cs_n;
SD_CLK 	<= zc_sclk when zc_cs_n = '0' else '1';
SD_DI 	<= zc_mosi when zc_cs_n = '0' else '1';

-------------------------------------------------------------------------------
-- Ports

-- #FD port correction
-- IN A, (#FD) - read a value from a hardware port (opcode DB FD)
-- OUT (#FD), A - writes the value of the second operand into the port given by the first operand (opcode D3 FD)
fd_sel <= '0' when (
	cpu_do_bus = x"DB" or cpu_do_bus = x"D3" or 
	cpu_di_bus = x"DB" or cpu_di_bus = x"D3") else '1'; 

-- latch opcode after M1 cycle (fd_sel of the clock where the T80 takes the opcode)
U_FD_PORT: entity work.strobe_reg
generic map(
	W					=> 1,
	INIT				=> '1'
)
port map(
	CLK				=> clk_bus,
	RESET				=> reset,
	STROBE_N			=> cpu_m1_n,
	D(0)				=> fd_sel,
	Q(0)				=> fd_port
);

-- Config PORT X"008B"
cs_008b <='1' when cpu_a_bus(15 downto 0)=X"008B" and cpu_iorq_n='0' and cpu_m1_n = '1' and ((cpm='1' and rom14='1') or (dos_act='1' and rom14='0')) else '0';

rom0 <= port_008b_reg(0);											-- 0 - ROM64Kb PAGE bit 0 Change
rom1 <= port_008b_reg(1);											-- 1 - ROM64Kb PAGE bit 1 Change
rom2 <= port_008b_reg(2);											-- 2 - ROM64Kb PAGE bit 2 Change
rom3 <= port_008b_reg(3);											-- 3 - ROM64Kb PAGE bit 3 Change
rom4 <= port_008b_reg(4); 											-- 4 - ROM64Kb PAGE bit 4 Change
rom5 <= port_008b_reg(5);										 	-- 5 - ROM64Kb PAGE bit 5 Change
onrom <= port_008b_reg(6);											-- 6 - Forced activation of the signal "DOS"
unlock_128 <= port_008b_reg(7);									-- 7 - Unlock 128 ROM page for DOS

-- Config PORT X"018B"
cs_018b <='1' when cpu_a_bus(15 downto 0)=X"018B" and cpu_iorq_n='0' and cpu_m1_n = '1' and ((cpm='1' and rom14='1') or (dos_act='1' and rom14='0')) else '0';

ram0 <= port_018b_reg(0);											-- 0 - RAM PAGE bit 0
ram1 <= port_018b_reg(1); 											-- 1 - RAM PAGE bit 1
ram2 <= port_018b_reg(2);										 	-- 2 - RAM PAGE bit 2
ram3 <= port_018b_reg(3);											-- 3 - RAM PAGE bit 3
ram4 <= port_018b_reg(4);											-- 3 - RAM PAGE bit 4
ram5 <= port_018b_reg(5);											-- 3 - RAM PAGE bit 5
ram6 <= port_018b_reg(6);											-- 3 - RAM PAGE bit 6
ram7 <= port_018b_reg(7);											-- 3 - RAM PAGE bit 7

-- Config PORT X"028B"
cs_028b <='1' when cpu_a_bus(15 downto 0)=X"028B" and cpu_iorq_n='0' and cpu_m1_n = '1' else '0';

hdd_off <= port_028b_reg(0);										-- 0 	- HDD_off
hdd_type <= port_028b_reg(1);										-- 1 	- HDD type Profi/Nemo
-- port_028b_reg(2)														-- 2 	- TurboFDC off: ignored, TurboFDC is always on (hrdy_fdc)
fdc_swap <= port_028b_reg(3);					-- 3 	- Floppy Disk Drive Selector Change
sound_off <= port_028b_reg(4);									-- 4 	- Sound_off
turbo_mode <= port_028b_reg(6 downto 5);				      -- 6,5 - Turbo Mode Selector 
lock_dffd <= port_028b_reg(7);								 	-- 7 	- Lock port DFFD

ext_rom_bank_pq <= ext_rom_bank when rom0 = '0' else "01";	-- ROMBANK ALT

rom14 <= port_7ffd_reg(4); -- rom bank
cpm 	<= port_dffd_reg(5); -- 1 - блокирует работу контроллера из ПЗУ TR-DOS и включает порты на доступ из ОЗУ (ROM14=0); При ROM14=1 - мод. доступ к расширен. периферии
worom <= port_dffd_reg(4); -- 1 - отключает блокировку порта 7ffd и выключает ПЗУ, помещая на его место ОЗУ из seg 00
ds80 	<= port_dffd_reg(7); -- 0 = seg05 spectrum bitmap, 1 = profi bitmap seg06 & seg 3a & seg 04 & seg 38
scr 	<= port_dffd_reg(6); -- памяти CPU на место seg 02, при этом бит D3 CMR0 должен быть в 1 (#8000-#BFFF)
sco 	<= port_dffd_reg(3); -- Выбор положения окна проецирования сегментов:
									-- 0 - окно номер 1 (#C000-#FFFF)
									-- 1 - окно номер 2 (#4000-#7FFF)

-- OCH: change decoding of #FE port when Nemo enabled
cs_xxfe <= '1' when (cpu_iorq_n = '0' and loa(0) = '0' and nemoide_en = '0' and 
							loa(7 downto 0) /= x"C4" and loa(7 downto 0) /= x"C6" ) or -- remove conflicts with OPL ports 
						  (cpu_iorq_n = '0' and loa(6 downto 0) = "1111110" and nemoide_en = '1') else '0';
cs_xx7e <= '1' when cs_xxfe = '1' and loa(7) = '0' else '0';
cs_eff7 <= '1' when cpu_iorq_n = '0' and cpu_m1_n = '1' and cpu_a_bus = X"EFF7" else '0';
cs_fffd <= '1' when cpu_iorq_n = '0' and cpu_m1_n = '1' and cpu_a_bus = X"FFFD" and fd_port = '1' else '0';
cs_dffd <= '1' when cpu_iorq_n = '0' and cpu_m1_n = '1' and cpu_a_bus = X"DFFD" and fd_port = '1' and lock_dffd = '0' else '0';
cs_7ffd <= '1' when cpu_iorq_n = '0' and cpu_m1_n = '1' and cpu_a_bus = X"7FFD" and fd_port = '1' else '0';
cs_1ffd <= '1' when cpu_iorq_n = '0' and cpu_m1_n = '1' and cpu_a_bus = X"1FFD" and fd_port = '1' else '0';
-- OCH: change decoding of #FD port when Nemo enabled
cs_xxfd <= '1' when (cpu_iorq_n = '0' and cpu_m1_n = '1' and hia(15) = '0' and loa(1) = '0' and nemoide_en = '0') or
						  (cpu_iorq_n = '0' and cpu_m1_n = '1' and hia(15) = '0' and loa = x"FD" and nemoide_en = '1') else '0';						  


-- RTC AS reg (address)
cs_rtc_as <= '1' when cpu_iorq_n = '0' and cpu_m1_n = '1' and
							(((loa = x"FF" or loa = x"BF") and ((cpm='1' and rom14='1') or (dos_act='1' and rom14='0'))) or
							 (cpu_a_bus = x"DFF7" and port_eff7_reg(7) = '1' and spec_io = '1')) -- Gluk: register number
				     else '0';
-- RTC DS reg (data)
cs_rtc_ds <= '1' when cpu_iorq_n = '0' and cpu_m1_n = '1' and 
							(((loa = x"DF" or loa = x"9F") and ((cpm='1' and rom14='1') or (dos_act='1' and rom14='0'))) or
							 (cpu_a_bus = x"BFF7" and port_eff7_reg(7) = '1' and spec_io = '1')) -- Gluk: data
				     else '0';
spec_io <= '1' when cpm = '0' and (dos_act = '0' or automap = '1') else '0';
nx_take <= '1' when spec_io = '1' and (cpu_a_bus = x"103B" or cpu_a_bus = x"113B" or cpu_a_bus = x"EFF7" or
                                      cpu_a_bus = x"DFF7" or cpu_a_bus = x"BFF7") else '0';
					  
-- port #7E - write by cpu_wr_n front
U_PORT_FE: entity work.strobe_reg
generic map(
	W					=> 8
)
port map(
	CLK				=> clk_bus,
	STROBE_N			=> cpu_wr_n,
	EN					=> cs_xxfe,
	D					=> cpu_do_bus,
	Q					=> port_xxfe_reg
);

--  Profi FDD

-- 1F 3F 5F 7F FF -- spectrum bdi
-- 1F 3F 5F 7F BF -- основная периферия в короткой адресации
					 
RT_F2_1 <='0' when (loa(7 downto 5)="001" and loa(1 downto 0)="11" and cpu_iorq_n='0') and ((cpm='1' and rom14='1') or (dos_act='1' and rom14='0')) else '1'; --6D
RT_F2_2 <='0' when loa(7 downto 5)="101" and loa(1 downto 0)="11" and cpu_iorq_n='0' and cpm='1' and dos_act='0' and rom14='0' else '1'; --75
RT_F2_3 <='0' when loa(7 downto 5)="111" and loa(1 downto 0)="11" and cpu_iorq_n='0' and cpm='0' and dos_act='1' and rom14='1' else '1'; --F3 and FB
fdd_cs_pff_n <= (RT_F2_1 and RT_F2_2 and RT_F2_3) or nx_take;

RT_F1_1 <= '0' when loa(7)='0' and loa(1 downto 0)="11" and cpu_iorq_n='0' and cpm='1' and dos_act='0' and rom14='0' else '1';
RT_F1_2 <= '0' when loa(7)='0' and loa(1 downto 0)="11" and cpu_iorq_n='0' and cpm='0' and dos_act='1' and rom14='1' else '1';
RT_F1 <= RT_F1_1 and RT_F1_2;
P0 <='0' when (loa(7)='1' and loa(4 downto 0)="00011" and cpu_iorq_n='0') and ((cpm='1' and rom14='1') or (dos_act='1' and rom14='0')) else '1';
fdd_cs_n <= (RT_F1 and P0) or nx_take;

-- Ports
process (reset, areset, clk_bus, ena_cpu, cpu_a_bus, dos_act, cs_xxfe, cs_eff7, cs_7ffd, cs_xxfd, port_7ffd_reg, port_1ffd_reg, cpu_mreq_n, cpu_m1_n, cpu_wr_n, cpu_do_bus, fd_port, cs_008b, kb_turbo, kb_turbo_old)
begin
	if reset = '1' then
		port_eff7_reg <= (others => '0');
		port_7ffd_reg <= (others => '0');
		port_1ffd_reg <= (others => '0');
		port_dffd_reg <= (others => '0');
		port_xxC7_reg <= (others => '0');
		port_xx87_reg <= (others => '0');
		port_xxA7_reg <= (others => '0');
		port_xxE7_reg <= (others => '0');
		port_xx67_reg <= (others => '0');
		port_008b_reg <= (others => '0');
		port_018b_reg <= (others => '0');
		port_028b_reg <= (others => '0');
		dos_act <= '1';
		kb_turbo_old <= "00";
		port_e3_reg(5 downto 0) <= (others => '0');
		port_e3_reg(7) <= '0';
		
	elsif rising_edge(clk_bus) then
			-- #xxE3
			if (cpu_iorq_n = '0' and cpu_wr_n = '0' and loa = x"E3" and cpm = '0' and divmmc_en = '1') then	
				port_e3_reg <=cpu_do_bus(7) & (port_e3_reg(6) or cpu_do_bus(6)) & cpu_do_bus(5 downto 0);
			end if;		
			
			-- #EFF7
			if cs_eff7 = '1' and cpu_wr_n = '0' then 
				port_eff7_reg <= cpu_do_bus; 
			end if;
			
			-- profi RTC #BF / #FF
			if cs_rtc_as = '1' and cpu_wr_n = '0' then 
				mc146818_a_bus <= cpu_do_bus(7 downto 0); 
			end if;

			-- #DFFD
			if cs_dffd = '1' and cpu_wr_n = '0' then
				port_dffd_reg <= cpu_do_bus;
			end if;
			
			-- #7FFD
			if cs_xxfd = '1' and cpu_wr_n = '0' and (port_7ffd_reg(5) = '0' or port_dffd_reg(4)='1') then -- short #FD
			   port_7ffd_reg(5 downto 0) <= cpu_do_bus(5 downto 0);
			end if;
			
			if cs_7ffd = '1' and cpu_wr_n = '0' and (port_7ffd_reg(5) = '0' or port_dffd_reg(4)='1') then -- full #7FFD
			   port_7ffd_reg(7 downto 6) <= cpu_do_bus(7 downto 6);
			end if;
			
			-- #1FFD
			if cs_1ffd = '1' and cpu_wr_n = '0' then
			   port_1ffd_reg <= cpu_do_bus;
			end if;

			-- #xxC7
			if cs_xxC7 = '1' and cpu_wr_n = '0' then
				port_xxC7_reg <= cpu_do_bus;
			end if;

			-- #xx87
			if cs_xx87 = '1' and cpu_wr_n = '0' then
				port_xx87_reg <= cpu_do_bus;
			end if;

			-- #xxA7
			if cs_xxA7 = '1' and cpu_wr_n = '0' then
				port_xxA7_reg <= cpu_do_bus;
			end if;

			-- #xxE7
			if cs_xxE7 = '1' and cpu_wr_n = '0' then
				port_xxE7_reg <= cpu_do_bus;
			end if;

			-- #xx67
			if cs_xx67 = '1' and cpu_wr_n = '0' then
				port_xx67_reg <= cpu_do_bus;
			end if;
			
			-- #008B
			if cs_008b = '1' and cpu_wr_n='0' then
				port_008b_reg <= cpu_do_bus;
			end if;
			
			-- #018B
			if cs_018b = '1' and cpu_wr_n='0' then
				port_018b_reg <= cpu_do_bus;
			end if;

			-- #028B
			if cs_028b = '1' and cpu_wr_n='0' then
				port_028b_reg <= cpu_do_bus;
			elsif kb_turbo /= kb_turbo_old then
				port_028b_reg (6 downto 5) <= kb_turbo (1 downto 0);
				kb_turbo_old <= kb_turbo;
			end if;
			
			-- TR-DOS FLAG
			if (((cpu_m1_n = '0' and cpu_mreq_n = '0' and hia = X"3D" and (rom14 = '1' or unlock_128 = '1')) or 
			(cpu_nmi_n = '0'  and DS80 = '0')) and port_dffd_reg(4) = '0') or (onrom = '1') then dos_act <= '1';
			elsif ((cpu_m1_n = '0' and cpu_mreq_n = '0' and hia(15 downto 14) /= "00") or (port_dffd_reg(4) = '1')) then dos_act <= '0'; end if;
				
	end if;
end process;

-- ROM page of the M1 cycle that enters TR-DOS (#3Dxx in the 48 ROM).
-- dos_act is set at the end of the first clock of /MREQ, the T80s samples the opcode at the end of T2:
-- with the CPU at 28 MHz (ENA_CPU on every clk_bus) /MREQ of the M1 cycle is one clock long, both happen
-- on the same edge and the opcode came from the old ROM page (the WAIT_C one-shot removed in 26103003 hid it).
-- dos_pre is registered at the end of T1 (A and /M1 are valid in T1, /MREQ comes at T2), so the DOS page
-- is on the SRAM address in T2 behind a 3-input function of registers (TS_SRAM_OUT); /MREQ keeps the
-- INT acknowledge (/M1 without /MREQ) out. dos_act takes over from the next clock.
process (clk_bus)
begin
	if rising_edge(clk_bus) then
		if cpu_m1_n = '0' and hia = X"3D" and (rom14 = '1' or unlock_128 = '1') and port_dffd_reg(4) = '0' then
			dos_pre <= '1';
		else
			dos_pre <= '0';
		end if;
	end if;
end process;
dos_rom <= dos_act or (dos_pre and not cpu_mreq_n);

-------------------------------------------------------------------------------
-- Audio 

speaker <= port_xxfe_reg(4);
TAPE_OUT <= port_xxfe_reg(3);

-- the tape monitor (modules rtl/audio/kg_tape_monitor.v, OSD "Tape monitor", index 20 on every board):
-- TAPE_IN and MIC (#FE bit 3) into the mix, a 1 held longer than 37 ms relaxes to 0 (an open input with
-- its pullup, MIC left at 1 by the ROM)
kb_tape_mon <= softsw_regs(20*8+1 downto 20*8);
U_TAPE_MON: entity work.kg_tape_monitor
generic map (
	CLK_HZ => 28000000, HOLD_US => 37000, LEVEL_IN => 4096, LEVEL_OUT => 2048
)
port map (
	clk => clk_bus, mode => kb_tape_mon, tape_in => TAPE_IN, tape_out => port_xxfe_reg(3),
	in_on => open, out_on => open, sample => tape_mon_sample
);
				
-- SAA1099
saa_wr_n <= '0' when (cpu_iorq_n = '0' and cpu_wr_n = '0' and loa = x"FF" and dos_act = '0') else '1';

---------------------------------------------------------------------------------
-- Port I/O

mc146818_wr <= '1' when (cs_rtc_ds = '1' and cpu_iorq_n = '0' and cpu_wr_n = '0' and cpu_m1_n = '1') else '0';

-- the data mode of the MC146818 (register B bit 2) as the CPU sets it (the firmware default: BCD)
process (clk_bus)
begin
	if rising_edge(clk_bus) then
		if mc146818_wr = '1' and mc146818_a_bus = x"0B" then
			rtc_dm_bin <= cpu_do_bus(2);
		end if;
	end if;
end process;

-- I2C of ZX Next with the DS1307 emulation: the RTC.SYS of esxDOS for the Next
U_NX_RTC: entity work.next_i2c_rtc
port map(
	CLK      => clk_bus,
	RESET    => reset,
	EN       => spec_io,
	A        => cpu_a_bus,
	DI       => cpu_do_bus,
	IORQ_N   => cpu_iorq_n,
	M1_N     => cpu_m1_n,
	RD_N     => cpu_rd_n,
	WR_N     => cpu_wr_n,
	DO       => nx_do,
	OE       => nx_oe,
	BIN_MODE => rtc_dm_bin,
	RTC_A    => nx_rtc_a,
	RTC_DI   => nx_rtc_di,
	RTC_WR   => nx_rtc_wr,
	RTC_DO   => mc146818_do_bus
);

-- the RTC registers: the CPU ports while it reads / writes the data port, the DS1307 otherwise (its accesses come
-- with the CPU writes to 103B / 113B, never in the same IO cycle)
rtc_a_mux <= mc146818_a_bus when cs_rtc_ds = '1' else nx_rtc_a;
rtc_di_mux <= cpu_do_bus when cs_rtc_ds = '1' else nx_rtc_di;
rtc_wr_n <= not (mc146818_wr or nx_rtc_wr);


-- SPI Z-controller + DivMMC 
zc_spi_start <= '1' when (loa = x"57" or (loa = x"EB" and cpm = '0' and divmmc_en = '1')) and cpu_iorq_n='0' and cpu_m1_n='1' and loader_act='0' else '0';
zc_wr_en <= '1' when zc_spi_start = '1' and cpu_wr_n='0' else '0';
zc_rd_en <= '1' when zc_spi_start = '1' and cpu_rd_n='0' else '0';
port77_wr <= '1' when (loa = x"77" or (loa = x"E7" and divmmc_en = '1')) and cpu_iorq_n='0' and cpu_m1_n='1' and cpu_wr_n='0' and loader_act='0' else '0';

process (port77_wr, loader_act, reset, clk_bus)
	begin
		if loader_act='1' or reset='1' then
			zc_cs_n <= '1';
		elsif clk_bus'event and clk_bus='1' then
			if port77_wr='1' then
				if loa = x"E7" then
					zc_cs_n <= cpu_do_bus(0);
				else
					zc_cs_n <= cpu_do_bus(1);
				end if;
			end if;
		end if;
end process;

U_ZC_SPI: entity work.zc_spi
port map(
	clk_sys       => clk_bus, -- 28/24
	ena           => '1', -- 28
	tx            => zc_wr_en,
	rx            => zc_rd_en,
	din           => cpu_do_bus,
	dout          => zc_do_bus,
	spi_clk       => zc_sclk,
	spi_di        => SD_DO,
	spi_do        => zc_mosi,
	spi_wait      => zc_busy
);

------------------------ divmmc-----------------------------
U_DIVMMC_MAP: entity work.divmmc_map
port map(
	CLK				=> clk_bus,
	RESET				=> reset,
	DIVMMC_EN		=> divmmc_en,
	A					=> cpu_a_bus,
	M1_N				=> cpu_m1_n,
	MREQ_N			=> cpu_mreq_n,
	MAPCOND			=> mapcond,
	AUTOMAP			=> automap
);

-------------------------------------------------------------------------------
-- CPU Data bus

process (selector, cpu_a_bus, gx0, serial_ms_do_bus, ram_do_bus, mc146818_do_bus, kb_do_bus, zc_do_bus, ts_do_bus, port_7ffd_reg, port_dffd_reg,
			vid_attr, port_eff7_reg, joy_bus, ms_z, ms_b, ms_x, ms_y, port_xxC7_reg, port_008b_reg,
			port_018b_reg, port_028b_reg, gs_do_bus, ide_do_bus, fdd_do_bus, TAPE_IN, 
			zifi_do_bus, zxuno_uart_do_bus, zxuno_addr_to_cpu, opl3_port_cs, opl3_do_bus)
begin
	case selector is
		when x"00" => cpu_di_bus <= ram_do_bus;
		when x"01" => cpu_di_bus <= mc146818_do_bus;
		when x"02" => cpu_di_bus <= GX0 & not(TAPE_IN) & kb_do_bus;
		when x"03" => cpu_di_bus <= zc_do_bus;
		when x"04" => cpu_di_bus <= "11111100";	
		when x"05" => cpu_di_bus <= joy_bus;
		when x"06" => cpu_di_bus <= ts_do_bus;
		when x"08" => cpu_di_bus <= port_dffd_reg;
		when x"09" => cpu_di_bus <= port_7ffd_reg;
		when x"0A" => cpu_di_bus <= ms_z(3 downto 0) & '1' & not(ms_b(2)) & not(ms_b(0)) & not(ms_b(1)); -- D0=right, D1 = left, D2 = middle, D3 = fourth, D4..D7 - wheel
		when x"0B" => cpu_di_bus <= ms_x;
		when x"0C" => cpu_di_bus <= ms_y;
		when x"0D" => cpu_di_bus <= x"FF"; -- zxuno uart 2 stub
		when x"0E" => cpu_di_bus <= serial_ms_do_bus;
		when x"0F" => cpu_di_bus <= zxuno_addr_to_cpu;
		when x"10" => cpu_di_bus <= zxuno_uart_do_bus;
		when x"11" => cpu_di_bus <= "0000" & port_xxC7_reg(3) & port_xxC7_reg(2) & '1' & '0';
		when x"12" => cpu_di_bus <= x"FF"; -- flash do bus stub
		when x"13" => cpu_di_bus <= port_008b_reg;
		when x"14" => cpu_di_bus <= port_018b_reg;
		when x"15" => cpu_di_bus <= port_028b_reg;
		when x"16" => cpu_di_bus <= zifi_do_bus;
		when x"17" => cpu_di_bus <= vid_attr;
		when x"18" => cpu_di_bus <= fdd_do_bus;
		when x"19" => cpu_di_bus <= ide_do_bus;
		when x"1A" => cpu_di_bus <= gs_do_bus;
		when x"1B" => cpu_di_bus <= opl3_do_bus;
		when x"1C" => cpu_di_bus <= nx_do;
		when others => cpu_di_bus <= (others => '1');
	end case;
end process;

selector <= 
	x"00" when (ram_oe_n = '0') else -- ram / rom
	x"01" when (cpu_iorq_n = '0' and cpu_rd_n = '0' and cpu_m1_n = '1' and cs_rtc_ds = '1') else -- rtc
	x"02" when (cs_xxfe = '1' and cpu_rd_n = '0') else 	-- Keyboard, port #FE
 	x"03" when (cpu_iorq_n = '0' and cpu_rd_n = '0' and cpu_m1_n = '1' and (loa = x"57" or (loa = x"EB" and cpm = '0' and divmmc_en = '1')) ) else 	-- Z-Controller + DivMMC
	x"04" when (cpu_iorq_n = '0' and cpu_rd_n = '0' and cpu_m1_n = '1' and loa = x"77") else 	-- Z-Controller
	x"05" when (cpu_iorq_n = '0' and cpu_rd_n = '0' and cpu_m1_n = '1' and loa = x"1F" and dos_act = '0' and cpm = '0' and joy_mode = "000") else -- Joystick, port #1F
	x"06" when (cs_fffd = '1' and cpu_rd_n = '0' and cpu_a_bus = x"FFFD") else 	-- TurboSound
	x"08" when (cs_dffd = '1' and cpu_rd_n = '0' and cpu_a_bus = x"DFFD") else		-- port #DFFD
	x"09" when (cs_7ffd = '1' and cpu_rd_n = '0' and cpu_a_bus = x"7FFD") else		-- port #7FFD
	x"0A" when (cpu_iorq_n = '0' and cpu_rd_n = '0' and cpu_a_bus = x"FADF" and cpm='0') else	-- Mouse z,b
	x"0B" when (cpu_iorq_n = '0' and cpu_rd_n = '0' and cpu_a_bus = x"FBDF" and cpm='0') else	-- Mouse x
	x"0C" when (cpu_iorq_n = '0' and cpu_rd_n = '0' and cpu_a_bus = x"FFDF" and cpm='0') else	-- Mouse y 
	x"0E" when (serial_ms_oe_n = '0' and ds80 = '1') else -- Serial mouse - конфликт с GS
	x"0F" when (cpu_iorq_n = '0' and cpu_rd_n = '0' and zxuno_addr_oe_n = '0') else -- ZX UNO Register
	x"10" when (cpu_iorq_n = '0' and cpu_rd_n = '0' and zxuno_uart_oe_n = '0') else -- ZX UNO UART
	x"11" when (cs_xxC7 = '1' and cpu_rd_n = '0') else
	x"12" when (cs_xxE7 = '1' and cpu_rd_n = '0') else
	x"13" when (cs_008b = '1' and cpu_rd_n = '0') else										-- port #008B
	x"14" when (cs_018b = '1' and cpu_rd_n = '0') else										-- port #018B
	x"15" when (cs_028b = '1' and cpu_rd_n = '0') else										-- port #028B
	x"16" when zifi_oe_n = '0' and cpu_iorq_n = '0' and cpu_rd_n = '0' else  		-- zifi
	x"17" when (vid_pff_cs = '1' and cpu_iorq_n = '0' and cpu_rd_n = '0' and loa = x"FF") and dos_act='0' and cpm = '0' and ds80 = '0' else -- Port FF select
	x"18" when (fdd_oe_n = '0' and cpu_iorq_n = '0' and cpu_rd_n = '0' and cpu_m1_n = '1') else 		-- fdd
	x"19" when (ide_oe_n = '0' and cpu_iorq_n = '0' and cpu_rd_n = '0' and cpu_m1_n = '1') else 		-- ide
	x"1A" when (gs_oe = '1' and cpu_iorq_n = '0' and cpu_rd_n = '0' and ds80 = '0') else 				-- gs
	x"1B" when (cpu_iorq_n = '0' and cpu_rd_n = '0' and cpm='0' and loa = x"C4") else 					-- opl status
	x"1C" when (nx_oe = '1') else																					-- I2C of ZX Next (103B / 113B)
	(others => '1');

ext_rom_bank <= kb_rom_bank;

-- trigger a reset signal on rom bank switch
process (CLK_BUS)
begin
	if rising_edge(CLK_BUS) then
		rom_bank_reset <= '0';
		if (prev_kb_rom_bank /= kb_rom_bank) or (prev_kb_divmmc_en /= kb_divmmc_en) then
			rom_bank_reset <= '1';
			prev_kb_rom_bank <= kb_rom_bank;
			prev_kb_divmmc_en <= kb_divmmc_en;
		end if;
	end if;
end process;

vid_scandoubler_enable <= not(kb_video);
divmmc_en   <= kb_divmmc_en;
nemoide_en  <= '1';

-- midi clk and reset
MIDI_RESET_N <= not reset;

-- video out
RGB_CLK      <= clk_rgb;
VGA_CLK      <= clk_vga;
RGB          <= vid_rgb_osd;
RGB_HS       <= vid_hsync;
RGB_VS       <= vid_vsync;
RGB_BLANK    <= vid_blank;
RGB_FRAME    <= vid_lock;
RGB_PIXEL    <= vid_active;
SCANDOUBLER  <= vid_scandoubler_enable;
VMODE        <= ds80 & kb_screen_mode & kb_vsync;

-- audio out
AUDIO_L      <= audio_mix_l;
AUDIO_R      <= audio_mix_r;
ADC_CLK      <= clk_adc;
BEEPER       <= speaker;

iowr <= '1' when cpu_iorq_n = '0' and cpu_wr_n = '0' and cpu_m1_n = '1' else '0';

-- dot matrix
u_matrix: entity work.dot_matrix
port map(
    clk => CLK_BUS,
    reset => areset,
    audio_l => audio_mix_l,
    audio_r => audio_mix_r,
    iowr    => iowr,
    ioa     => cpu_a_bus,
    iod     => cpu_do_bus,
    cmd_wr  => matrix_cmd_wr,
    cmd     => matrix_cmd
);

end Behavioral;

