# cocotb tb to test syncfifo, notice that sync_fifo_model uses self.depth as depth + 1, as working model is depth + 1 
import cocotb
from cocotb.triggers import Timer, RisingEdge, FallingEdge, ReadOnly, NextTimeStep
from cocotb.clock import Clock
from cocotb.utils import get_sim_time
from cocotb_tools.runner import get_runner
import random
import os
from pathlib import Path


#TODO maybe move to pyuvm? looks like a good idea for portability of AXIS tests

class sync_fifo_model():
  def __init__(self, depth):
    if(depth == 0):
      raise IndexError("0 Depth of FIFO")
    #NOTE change this for other modules
    self.depth = depth 
    self.level = 0
    self.fifo = [0 for i in range(depth+1)]

  def is_empty(self):
    return self.level == 0

  def is_full(self) -> bool:
    return self.level == self.depth

  def read (self):
    if (self.level == 0):
      return 0

    out = self.fifo.pop(0)
    self.fifo.append(0)
    self.level = self.level - 1
    return out
    
  def write(self, data):
    if (self.level == self.depth):
      return

    self.fifo[self.level] = data
    self.level = self.level + 1

@cocotb.test()
async def random_data_AXIS(dut):
  """
  Sending random data over AXI-Stream to test backpressure and check alignement with protocol  
  """
  #NOTE depth here is static
  fifo_type = str(dut.TYPE.value)
  fifo_type = int(fifo_type, 2).to_bytes(len(fifo_type) // 8, 'big').decode()
  if(fifo_type == "CIRCULAR"):
    fifo = sync_fifo_model(depth = int(dut.DEPTH.value) + 1)
  elif(fifo_type == "LINEAR-SHIFT"):
    fifo = sync_fifo_model(depth = int(dut.DEPTH.value))
  else:
    assert False
  cocotb.start_soon(Clock(dut.clk, 1, unit="ns").start())
  
  dut.rst_n.value = 0
  dut.s_axis_tvalid.value = 0
  dut.s_axis_tdata.value = 0
  dut.m_axis_tready.value = 0
  await RisingEdge(dut.clk)
  await RisingEdge(dut.clk)
  dut.rst_n.value = 1
  await RisingEdge(dut.clk)
  await RisingEdge(dut.clk)
  
  for test_index in range(100000):

    await ReadOnly()
    assert dut.empty.value == fifo.is_empty()
    assert dut.full.value == fifo.is_full()

    ready_in  = int(dut.s_axis_tready.value)
    valid_out = int(dut.m_axis_tvalid.value)
    got_data  = int(dut.m_axis_tdata.value)

    await NextTimeStep()
    dut.m_axis_tready.value = 0
    dut.s_axis_tvalid.value = 0
    dut.s_axis_tdata.value = 0

    test = random.randint(0,3)
    if test == 0: #write
      
      if(ready_in == 1):
        assert fifo.is_full() == 0 # here full is pulled without delay, so we can check here
        data = random.randint(0,(2**8)-1)
        dut.s_axis_tvalid.value = 1
        dut.s_axis_tdata.value = data
        fifo.write(data)
      else:
        assert fifo.is_full() == 1

    elif test == 1: #read
      
      # no else part as it does not indicate emptiness due to delay
      if(valid_out == 1):
        assert fifo.is_empty() == 0
        dut.m_axis_tready.value = 1
        assert got_data == fifo.read()
    
    elif test == 2: #write and read

      if(ready_in):
        assert fifo.is_full() == 0
        data = random.randint(0,(2**8)-1)
        dut.s_axis_tvalid.value = 1
        dut.s_axis_tdata.value = data
        fifo.write(data)
      else:
        assert fifo.is_full() == 1

      #same no check of empty, we may be not empty and not outputting due to delay
      if(valid_out):
        dut.m_axis_tready.value = 1
        assert got_data == fifo.read()

    elif test == 3: #wait 1 cycle
      pass
    
    await RisingEdge(dut.clk)
    


def run_sim(fifo_type: str = "CIRCULAR", width: int = 8, depth: int = 8, waves: bool = False,):
  sim = os.getenv("SIM", "verilator")
  verif_dir = Path(__file__).resolve().parent
  rtl_dir = verif_dir.parent / "src"

  sources = [rtl_dir / "sync_fifo.sv"]
  build_dir = verif_dir / "sim_build" / f"{fifo_type.lower()}_w{width}_d{depth}"

  build_args = ["--timing", "-Wall"]
  if waves:
    build_args += ["--trace", "--trace-fst", "--trace-structs"]
  if os.getenv("COVERAGE", "0") == "1":
    build_args += ["--coverage"]

  runner = get_runner(sim)
  runner.build(
    sources=sources,
    hdl_toplevel="sync_fifo",
    parameters={
        "W": width,
        "DEPTH": depth,
        "TYPE": f'"{fifo_type}"',
    },
    build_args=build_args,
    build_dir=build_dir,
    waves=waves,
    always=True,
  )

  runner.test(
    hdl_toplevel="sync_fifo",
    test_module=Path(__file__).stem,
    build_dir=build_dir,
    waves=waves,
  )

if __name__ == "__main__":
  enable_waves = os.getenv("WAVES", "0") == "1"
  for arch in ("CIRCULAR", "LINEAR-SHIFT"):
    run_sim(fifo_type=arch, width=8, depth=8, waves=enable_waves)