# Configure vivado project
open_project prova_finale_reti_logiche.xpr
set_property top project_reti_logiche [current_fileset]

# starts simulation
launch_simulation -mode post-synthesis -type functional

# Run all testbench
run all

