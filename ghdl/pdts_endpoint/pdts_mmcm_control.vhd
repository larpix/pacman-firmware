library ieee;
use ieee.std_logic_1164.all;

entity pdts_mmcm_control is
  port (
    axi_reset    : in  std_logic;
    pdts_ready   : in  std_logic;
    clock_select : in  std_logic;
    reset_mmcm   : out std_logic
  );
end entity;

architecture rtl of pdts_mmcm_control is
begin
  reset_mmcm <= axi_reset when clock_select = '0' else not pdts_ready;
end architecture;
