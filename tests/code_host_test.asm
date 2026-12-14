// user/apps/code/tests/code_host_test.asm — Host Verification Binary for Code Themes, Grammars, TextMate & Lua Plugins

if_abi darwin_a64
    org 0x100000000
    import "std/macho64_exe.asm" as mo_exe
    import "std/abi/darwin.asm" as dsys
else
    org 0x400000
    import "std/elf64_exe.asm" as elf_exe
    import "std/abi/linux.asm" as lsys
end
import "std/os/io.asm" as osio
import "std/mem.asm" as mem
import "std/toml.asm" as toml
import "std/parse.asm" as parse
import "std/json.asm" as json
import "user/lib/gfx/color.asm" as color
import "kahlua/lib.asm" as klua
import "user/apps/code/themes.asm" as themes
import "user/apps/code/grammar.asm" as grammar
import "user/apps/code/plugins.asm" as plugins
import "user/apps/code/tests/test_core.asm" as tcore

PLUGIN_HEAP_BYTES = 524288
JSON_TOK_CAP      = 2048

ehdr:
if_abi darwin_a64
    emit mo_exe.hdr_minimal_bss(entry=_start, base=ehdr, text_end=text_end, file_end=file_end, bss_size=bss_end - bss_start)
else
    emit elf_exe.wx(entry=_start, text_end=text_end, mem_end=bss_end)
end

contract plugin_dispatch_trampoline
    inputs    abi.arg0, abi.arg1, abi.arg2
    outputs   abi.ret0
    clobbers  abi.volatile_gp, flags
    stack_net 0
end

// ---- Code ----
    // plugin_dispatch_trampoline(vm_ptr, nat_id, nargs) -> nret
    align 4
    plugin_dispatch_trampoline:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3
            a3 := a2
            a2 := a1
            a1 := a0
            addr @a0, g_plug_host
            tail_invoke plugins.handle_native
        end

    align 4
    _start:
if_abi darwin_a64
        bl host_main
        mov x16, dsys.SYS_EXIT
        svc 0x80
        brk 0
elseif_arch aarch64
        bl host_main
        mov x8, lsys.SYS_EXIT_GROUP
        svc 0
        brk 0
else
        and rsp, -16
        call host_main
        mov rdi, rax
        mov eax, lsys.SYS_EXIT_GROUP
        syscall
        ud2
end

    align 4
    host_main:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2
            let r0 @ abi.ret0, t0 @ abi.t0, t1 @ abi.t1, code_s @ abi.s0
            frame save abi.lr, abi.s0, align 16

            addr @t0, g_assets
            addr @t1, inc_mocha
            mem64[t0 + tcore.TestAssets.theme_mocha_p] = t1
            movi @t1, inc_mocha_end - inc_mocha
            mem64[t0 + tcore.TestAssets.theme_mocha_n] = t1

            addr @t1, inc_dracula
            mem64[t0 + tcore.TestAssets.theme_dracula_p] = t1
            movi @t1, inc_dracula_end - inc_dracula
            mem64[t0 + tcore.TestAssets.theme_dracula_n] = t1

            addr @t1, inc_solar
            mem64[t0 + tcore.TestAssets.theme_solar_p] = t1
            movi @t1, inc_solar_end - inc_solar
            mem64[t0 + tcore.TestAssets.theme_solar_n] = t1

            addr @t1, inc_rust
            mem64[t0 + tcore.TestAssets.gram_rust_p] = t1
            movi @t1, inc_rust_end - inc_rust
            mem64[t0 + tcore.TestAssets.gram_rust_n] = t1

            addr @t1, inc_lua
            mem64[t0 + tcore.TestAssets.gram_lua_p] = t1
            movi @t1, inc_lua_end - inc_lua
            mem64[t0 + tcore.TestAssets.gram_lua_n] = t1

            addr @t1, inc_toml
            mem64[t0 + tcore.TestAssets.gram_toml_p] = t1
            movi @t1, inc_toml_end - inc_toml
            mem64[t0 + tcore.TestAssets.gram_toml_n] = t1

            addr @t1, inc_json
            mem64[t0 + tcore.TestAssets.gram_json_p] = t1
            movi @t1, inc_json_end - inc_json
            mem64[t0 + tcore.TestAssets.gram_json_n] = t1

            addr @t1, inc_wc
            mem64[t0 + tcore.TestAssets.plug_wc_p] = t1
            movi @t1, inc_wc_end - inc_wc
            mem64[t0 + tcore.TestAssets.plug_wc_n] = t1

            addr @t1, plugin_dispatch_trampoline
            mem64[t0 + tcore.TestAssets.plugin_dispatch] = t1
            addr @t1, g_plug_heap
            mem64[t0 + tcore.TestAssets.plugin_heap_p] = t1
            movi @t1, PLUGIN_HEAP_BYTES
            mem64[t0 + tcore.TestAssets.plugin_heap_n] = t1

            addr @t1, g_theme_reg
            mem64[t0 + tcore.TestAssets.theme_reg] = t1
            addr @t1, g_gram_reg
            mem64[t0 + tcore.TestAssets.gram_reg] = t1
            addr @t1, g_plug_host
            mem64[t0 + tcore.TestAssets.plug_host] = t1
            addr @t1, g_json_toks
            mem64[t0 + tcore.TestAssets.json_toks] = t1
            movi @t1, JSON_TOK_CAP
            mem32[t0 + tcore.TestAssets.json_cap] = t1:32

            a0 := t0
            invoke tcore.run_all_tests
            code_s := r0

            if code_s == 0 then
                a0 = 1
                addr @a1, msg_pass
                movi @a2, msg_pass_end - msg_pass
                invoke osio.write_all
            else
                a0 = 1
                addr @a1, msg_fail
                movi @a2, msg_fail_end - msg_fail
                invoke osio.write_all
            end

            r0 := code_s
            end
            ret
        end

    emit osio.text
    emit mem.text
    emit toml.text
    emit parse.text
    emit json.text
    emit color.text
    emit klua.text
    emit themes.text
    emit grammar.text
    emit plugins.text
    emit tcore.text

align 8
    msg_pass: byte "[PASS] code_host_test: themes + headerbar + ruby-grammar + textmate + redos + kahlua-plugins\n"
    msg_pass_end:
    msg_fail: byte "[FAIL] code_host_test failed (see exit code)\n"
    msg_fail_end:

    inc_mocha:   incbin "user/apps/code/themes/catppuccin-mocha.toml"
    inc_mocha_end:
    inc_dracula: incbin "user/apps/code/themes/dracula.toml"
    inc_dracula_end:
    inc_solar:   incbin "user/apps/code/themes/solarized-light.toml"
    inc_solar_end:
    inc_rust:    incbin "user/apps/code/grammars/rust.toml"
    inc_rust_end:
    inc_lua:     incbin "user/apps/code/grammars/lua.toml"
    inc_lua_end:
    inc_toml:    incbin "user/apps/code/grammars/toml.toml"
    inc_toml_end:
    inc_json:    incbin "user/apps/code/grammars/json.tmLanguage.json"
    inc_json_end:
    inc_wc:      incbin "user/apps/code/plugins/word-count.lua"
    inc_wc_end:

    emit color.rodata
    emit klua.rodata
    emit themes.rodata
    emit grammar.rodata
    emit plugins.rodata
    emit tcore.rodata
text_end:
if_abi darwin_a64
    align 0x4000
else
    align 0x1000
end
file_end:

region bss, address=file_end
bss_start:
    g_assets:    reserve u8[tcore.TestAssets.SIZE], align=16
    g_theme_reg: reserve u8[themes.ThemeRegistry.SIZE], align=16
    g_gram_reg:  reserve u8[grammar.GrammarRegistry.SIZE], align=16
    g_plug_host: reserve u8[plugins.PluginHost.SIZE], align=16
    g_json_toks: reserve u8[JSON_TOK_CAP * json.JsonToken.SIZE], align=16
    g_plug_heap: reserve u8[PLUGIN_HEAP_BYTES], align=16
bss_end:
end
