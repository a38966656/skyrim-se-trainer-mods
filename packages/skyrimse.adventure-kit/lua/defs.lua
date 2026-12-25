return { prepare={}, scripts={
    ["15482"] = { name = "Always 1 werewolf/vampire perk", deps = {},
      enable = [[
aobScanModule(e15482_werevampPerkCI, SkyrimSE.exe, 48 85 ED 74 0B F3)
alloc(e15482_newmem, 2048)
label(e15482_returnhere)
e15482_newmem:
  test rbp,rbp
  je e15482_exit
  mov dword ptr [rbp+0x34],0x3F800000
e15482_originalcode:
  cvttss2si rdi,[rbp+0x34]
  cmp eax,edi
  cmovb edi,eax
e15482_exit:
  jmp e15482_returnhere
e15482_werevampPerkCI:
  jmp qword ptr [e15482_newmem_addr]
e15482_newmem_addr:
  .dq e15482_newmem
  .db 0x90, 0x90
e15482_returnhere:
registerSymbol(e15482_werevampPerkCI)
]],
      disable = [[
e15482_werevampPerkCI:
  .db 0x48, 0x85, 0xED, 0x74, 0x0B, 0xF3, 0x48, 0x0F, 0x2C, 0x7D, 0x34, 0x3B, 0xC7, 0x0F, 0x42, 0xF8
dealloc(e15482_newmem)
unregisterSymbol(e15482_werevampPerkCI)
]] },
    ["15483"] = { name = "Always 0 werewolf/vampire perk", deps = {},
      enable = [[
aobScanModule(e15483_werevampPerkCI, SkyrimSE.exe, 48 85 ED 74 0B F3)
alloc(e15483_newmem, 2048)
label(e15483_returnhere)
e15483_newmem:
  test rbp,rbp
  je e15483_exit
  mov dword ptr [rbp+0x34],0x0
e15483_originalcode:
  cvttss2si rdi,[rbp+0x34]
  cmp eax,edi
  cmovb edi,eax
e15483_exit:
  jmp e15483_returnhere
e15483_werevampPerkCI:
  jmp qword ptr [e15483_newmem_addr]
e15483_newmem_addr:
  .dq e15483_newmem
  .db 0x90, 0x90
e15483_returnhere:
registerSymbol(e15483_werevampPerkCI)
]],
      disable = [[
e15483_werevampPerkCI:
  .db 0x48, 0x85, 0xED, 0x74, 0x0B, 0xF3, 0x48, 0x0F, 0x2C, 0x7D, 0x34, 0x3B, 0xC7, 0x0F, 0x42, 0xF8
dealloc(e15483_newmem)
unregisterSymbol(e15483_werevampPerkCI)
]] },
}, managed={}, exclusive={beast={"15482","15483"}},
  pointers = {
    ["15475"] = { name = "+1 Perkpoint", base = "phero", offsets = {2833}, dataType = 1, op = "add", value = 1, default = nil, signed = false, bitStart = 0, bitLength = 0, min = 0, max = 255 },
    ["15476"] = { name = "-1 Perkpoint", base = "phero", offsets = {2833}, dataType = 1, op = "subtract", value = 1, default = nil, signed = false, bitStart = 0, bitLength = 0, min = 0, max = 255 },
  },
}
