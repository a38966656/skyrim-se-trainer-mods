return {
  ["identity"] = {
    ["s"] = "S001",
    ["pattern"] = "48 8B 01 FF 90 80 03 00 00 48 85 C0 74 23 48",
    ["original"] = "48 8B 01 FF 90 80 03 00 00 48 85 C0",
    ["cells"] = { "health", "mana", "stamina", "actor", "souls", "speed", "stats" },
    ["offset"] = 0,
    ["body"] = [[push rax
lea rax,[rcx+0x238]
mov [identity_health],rax
lea rax,[rcx+0x244]
mov [identity_mana],rax
lea rax,[rcx+0x250]
mov [identity_stamina],rax
mov [identity_actor],rcx
mov rax,[rcx+0x220]
mov [identity_souls],rax
mov rax,[rcx+0xE60]
mov [identity_speed],rax
mov rax,[rcx+0x210]
mov [identity_stats],rax
pop rax]],
  },
  ["damage"] = {
    ["s"] = "S001",
    ["pattern"] = "F3 0F 11 34 AF 48 8B CB F3 0F 5C F1",
    ["original"] = "F3 0F 11 34 AF 48 8B CB F3 0F 5C F1",
    ["cells"] = { "health", "stamina", "mana", "kill" },
    ["offset"] = 0,
    ["body"] = [[push rax
lea rax,[rdi+rbp*4]
cmp rax,[{health}]
je damage_healthcase
cmp rax,[{mana}]
je damage_manacase
cmp rax,[{stamina}]
je damage_staminacase
cmp rdx,0x18
jne damage_done
cmp dword ptr [damage_kill],0
je damage_done
cmp qword ptr [{health}],0
je damage_done
cmp dword ptr [rax],0
je damage_done
mov dword ptr [rax],0xC9742400
movss xmm6,[rax]
jmp damage_done
damage_healthcase:
cmp dword ptr [damage_health],0
jne damage_zero
jmp damage_done
damage_manacase:
cmp dword ptr [damage_mana],0
jne damage_zero
jmp damage_done
damage_staminacase:
cmp dword ptr [damage_stamina],0
je damage_done
damage_zero:
xorps xmm6,xmm6
damage_done:
pop rax]],
  },
  ["perks"] = {
    ["s"] = "S010",
    ["pattern"] = "0F B6 80 11 0B 00 00",
    ["original"] = "0F B6 80 11 0B 00 00",
    ["cells"] = {},
    ["offset"] = 0,
    ["body"] = [[cmp rax,[{actor}]
jne perks_done
mov byte ptr [rax+0xB11],0x63
perks_done:]],
  },
  ["speed"] = {
    ["s"] = "S011",
    ["pattern"] = "F3 0F 10 96 8C 00 00 00 0F 28 C2 F3 41 0F 59 C2",
    ["original"] = "F3 0F 10 96 8C 00 00 00 0F 28 C2 F3 41 0F 59 C2",
    ["cells"] = { "mult" },
    ["skip"] = true,
    ["offset"] = 0,
    ["body"] = [[movss xmm2,[rsi+0x8C]
push rdi
mov rdi,[{speed}]
cmp rsi,rdi
jne speed_done
cmp dword ptr [speed_mult],0
je speed_done
mulss xmm2,dword ptr [speed_mult]
speed_done:
pop rdi
movaps xmm0,xmm2
mulss xmm0,xmm10]],
  },
  ["shout"] = {
    ["s"] = "S012",
    ["pattern"] = "48 8B 41 10 48 85 C0 74 05 F3 0F 11 48 18 C3",
    ["original"] = "48 8B 41 10 48 85 C0 74 05 F3 0F 11 48 18 C3",
    ["cells"] = {},
    ["skip"] = true,
    ["offset"] = 0,
    ["body"] = [[mov rax,[rcx+0x10]
test rax,rax
je shout_done
xorps xmm1,xmm1
movss [rax+0x18],xmm1
shout_done:
ret]],
  },
  ["souls"] = {
    ["s"] = "S013",
    ["pattern"] = "F3 0F 10 41 04 F3 0F 58 01 F3 0F 58 41 08 C3",
    ["original"] = "F3 0F 10 41 04 F3 0F 58 01 F3 0F 58 41 08 C3",
    ["cells"] = {},
    ["skip"] = true,
    ["offset"] = 0,
    ["body"] = [[push rsi
mov rsi,[{souls}]
cmp rcx,rsi
jng souls_done
add rsi,0x100
cmp rcx,rsi
jg souls_done
mov dword ptr [rcx],0x4479C000
souls_done:
pop rsi
movss xmm0,[rcx+4]
addss xmm0,[rcx]
addss xmm0,[rcx+8]
ret]],
  },
  ["fall_a"] = {
    ["s"] = "FLiNG S008",
    ["pattern"] = "0F 28 F0 0F 57 C9 0F 2F F1 76 ?? ?? ?? 01 ?? 33 C0",
    ["original"] = "0F 28 F0 0F 57 C9",
    ["cells"] = {},
    ["skip"] = true,
    ["offset"] = 0,
    ["body"] = [[xorps xmm0,xmm0
movaps xmm6,xmm0
xorps xmm1,xmm1]],
  },
  ["fall_b"] = {
    ["s"] = "FLiNG S009",
    ["pattern"] = "0F 28 F0 0F 57 C9 0F 2F F1 0F 86 ?? ?? 00 00 ?? ?? 01 ?? 33 C0",
    ["original"] = "0F 28 F0 0F 57 C9",
    ["cells"] = {},
    ["skip"] = true,
    ["offset"] = 0,
    ["body"] = [[xorps xmm0,xmm0
movaps xmm6,xmm0
xorps xmm1,xmm1]],
  },
  ["jump_a"] = {
    ["s"] = "FLiNG S006",
    ["pattern"] = "0F 11 8F 90 00 00 00 FF 50 ?? F3 0F 10",
    ["original"] = "0F 11 8F 90 00 00 00",
    ["cells"] = { "mult" },
    ["skip"] = true,
    ["offset"] = 0,
    ["body"] = [[movups xmmword ptr [rdi+0x90],xmm1
cmp dword ptr [jump_a_mult],0
je jump_a_done
fld dword ptr [rdi+0x98]
fmul dword ptr [jump_a_mult]
fstp dword ptr [rdi+0x98]
jump_a_done:]],
  },
  ["jump_b"] = {
    ["s"] = "FLiNG S007",
    ["pattern"] = "0F 29 8F 90 00 00 00 FF 50 ?? 0F 28",
    ["original"] = "0F 29 8F 90 00 00 00",
    ["cells"] = { "mult" },
    ["skip"] = true,
    ["offset"] = 0,
    ["body"] = [[movaps xmmword ptr [rdi+0x90],xmm1
cmp dword ptr [jump_b_mult],0
je jump_b_done
fld dword ptr [rdi+0x98]
fmul dword ptr [jump_b_mult]
fstp dword ptr [rdi+0x98]
jump_b_done:]],
  },
}
