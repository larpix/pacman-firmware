set_false_path -from [get_clocks -of_objects [get_pins zsys_i/clk_wiz_0/inst/mmcm_adv_inst/CLKOUT0]] -to [get_clocks clk_fpga_0]


create_clock -period 16.000 -name dts_d [get_ports cdr_clk_p]

set_clock_groups -asynchronous \
-group [get_clocks -include_generated_clocks dts_d] \
-group [get_clocks -include_generated_clocks clk_fpga_0] \
-group [get_clocks -include_generated_clocks clk_fpga_1] \
-group [get_clocks -include_generated_clocks clk_out1_zsys_clk_wiz_0_0_1] \
-group [get_clocks -include_generated_clocks clk_out1_zsys_clk_wiz_0_0_2] \

set_false_path -from [get_ports {cdr_clk_*}] -to [get_clocks -include_generated_clocks dts_d]