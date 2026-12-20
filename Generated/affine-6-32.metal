// Generated from KIR by the Metal printer. Do not edit.
#include <metal_stdlib>
using namespace metal;

#ifndef KIR_HELPER_FAULT_WRITE
#define KIR_HELPER_FAULT_WRITE
static __attribute__((noinline)) void kir_fault_write(device atomic_uint* kir_fault, uint kir_f_want, uint code, ulong detail) {
    uint kir_f_old = atomic_load_explicit(&kir_fault[2], memory_order_relaxed);
    while (true) {
        const uint kir_f_low = kir_f_old & 0x7fffffffu;
        if (kir_f_low != 0u && kir_f_low <= kir_f_want) { break; }
        if ((kir_f_old & 0x80000000u) != 0u) {
            kir_f_old = atomic_load_explicit(&kir_fault[2], memory_order_relaxed);
            continue;
        }
        if (atomic_compare_exchange_weak_explicit(&kir_fault[2], &kir_f_old, kir_f_want | 0x80000000u, memory_order_relaxed, memory_order_relaxed)) {
            atomic_thread_fence(mem_flags::mem_device, memory_order_seq_cst, thread_scope_device);
            atomic_store_explicit(&kir_fault[0], code, memory_order_relaxed);
            atomic_store_explicit(&kir_fault[4], uint(detail), memory_order_relaxed);
            atomic_store_explicit(&kir_fault[5], uint(detail >> 32), memory_order_relaxed);
            atomic_thread_fence(mem_flags::mem_device, memory_order_seq_cst, thread_scope_device);
            atomic_store_explicit(&kir_fault[2], kir_f_want, memory_order_relaxed);
            break;
        }
    }
}
#endif

kernel void packWeights(
    device const float* b_b0 [[buffer(0)]],
    device const float* b_b1 [[buffer(1)]],
    device const float* b_b2 [[buffer(2)]],
    device uint* b_b3 [[buffer(3)]],
    constant uint2* k_stage [[buffer(4)]],
    device atomic_uint* kir_fault [[buffer(5)]],
    uint3 kir_tid [[thread_position_in_threadgroup]],
    uint3 kir_gid [[threadgroup_position_in_grid]],
    uint3 kir_gsz [[threads_per_threadgroup]],
    uint kir_sl [[thread_index_in_simdgroup]])
{
    const ulong kir_global_lane_x = (ulong)kir_gid.x * (ulong)kir_gsz.x + (ulong)kir_tid.x;
    long v128;
    float v538;
    float v539;
    float v542;
    float v545;
    float v546;
    float v554;
    float v566;
    float v569;
    float v570;
    float v572;
    float v575;
    float v576;
    float v581;
    float v582;
    float v583;
    float v589;
    float v592;
    ulong v594;
    long v596;
    long v600;
    float v609;
    float v612;
    float v613;
    float v615;
    float v618;
    float v619;
    float v624;
    float v625;
    float v626;
    float v632;
    float v635;
    ulong v637;
    long v639;
    long v643;
    float v652;
    float v655;
    float v656;
    float v658;
    float v661;
    float v662;
    float v667;
    float v668;
    float v669;
    float v675;
    float v678;
    ulong v680;
    long v682;
    long v686;
    float v695;
    float v698;
    float v699;
    float v701;
    float v704;
    float v705;
    float v710;
    float v711;
    float v712;
    float v718;
    float v721;
    ulong v723;
    long v725;
    long v729;
    float v738;
    float v741;
    float v742;
    float v744;
    float v747;
    float v748;
    float v753;
    float v754;
    float v755;
    float v761;
    float v764;
    ulong v766;
    long v768;
    long v772;
    float v781;
    float v784;
    float v785;
    float v787;
    float v790;
    float v791;
    float v796;
    float v797;
    float v798;
    float v804;
    float v807;
    ulong v809;
    long v811;
    long v815;
    ulong v821;
    long v828;
    ulong v835;
    long v842;
    ulong v849;
    long v856;
    ulong v863;
    long v870;
    long v878;
    ulong v881;
    long v888;
    long v892;
    ulong v898;
    long v905;
    ulong v910;
    long v917;
    ulong v924;
    long v931;
    ulong v938;
    long v945;
    ulong v952;
    long v959;
    long v967;
    ulong v970;
    long v977;
    ulong v984;
    long v991;
    ulong v996;
    long v1003;
    ulong v1010;
    long v1017;
    ulong v1024;
    long v1031;
    ulong v1038;
    long v1045;
    ulong v1052;
    long v1059;
    if ((((ulong)kir_global_lane_x) >= ((ulong)((uint)((ulong)((long)((constant uint*)k_stage)[6])) * (uint)((ulong)((long)((constant uint*)k_stage)[7])))))) {
        return;
    } else {
        v128 = 0l;
        const long v536 = ((long)((uint)((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[4]))) + (uint)((long)(((uint)((uint)((uint)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u))) * (uint)((uint)16l)))) >> 5))));
        if ((((long)((uint)((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[4]))) + (uint)((long)(((uint)((uint)((uint)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u))) * (uint)((uint)16l)))) >> 5)))) >= 32768l)) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483649u, ulong(((long)((uint)((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[4]))) + (uint)((long)(((uint)((uint)((uint)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u))) * (uint)((uint)16l)))) >> 5))))));
                return;
            }
        }
        const float v537 = b_b1[v536];
        v538 = v537;
        v539 = 0.0f;
        const bool v540 = (v538 > v539);
        const bool v541 = v540;
        if (v541) {
            v542 = 1.0f;
            const float v543 = (v542 / v538);
            const float v544 = v543;
            v545 = v544;
        } else {
            v546 = 0.0f;
            v545 = v546;
        }
        const long v552 = ((long)((uint)((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[4]))) + (uint)((long)(((uint)((uint)((uint)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u))) * (uint)((uint)16l)))) >> 5))));
        if ((((long)((uint)((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[4]))) + (uint)((long)(((uint)((uint)((uint)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u))) * (uint)((uint)16l)))) >> 5)))) >= 32768l)) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483649u, ulong(((long)((uint)((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[4]))) + (uint)((long)(((uint)((uint)((uint)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u))) * (uint)((uint)16l)))) >> 5))))));
                return;
            }
        }
        const float v553 = b_b2[v552];
        v554 = v553;
        const long v565 = (((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + (((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)));
        v566 = 63.0f;
        if (((((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + (((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l))) < 0l)) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483649u, ulong((((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + (((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)))));
                return;
            }
        }
        if (((((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + (((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l))) >= 1048576l)) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483649u, ulong((((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + (((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)))));
                return;
            }
        }
        const float v568 = b_b0[v565];
        v569 = v568;
        v570 = v566;
        v572 = 0.0f;
        const bool v573 = (v545 <= v572);
        const bool v574 = v573;
        if (v574) {
            v575 = 8388608.0f;
            v576 = v575;
        } else {
            const float v577 = (v569 - v554);
            const float v578 = v577;
            const float v579 = (v578 * v545);
            const float v580 = v579;
            v581 = 0.0f;
            v582 = v580;
            v583 = v581;
            const bool v584 = (v582 < v583);
            const bool v585 = v584;
            const bool v587 = (v582 > v570);
            const bool v588 = v587;
            const float v586 = (v585 ? v583 : (v588 ? v570 : v582));
            v589 = 8388608.0f;
            const float v590 = (v586 + v589);
            const float v591 = v590;
            v576 = v591;
        }
        v592 = v576;
        const uint v593 = as_type<uint>(v592);
        v594 = ((ulong)v593);
        const long v595 = ((long)v594);
        v596 = v595;
        const long v597 = (v596 & 63l);
        const long v598 = v597;
        const long v599 = v598;
        v600 = v599;
        const long v608 = (((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + ((((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)) + 1l));
        v609 = 63.0f;
        if (((((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + ((((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)) + 1l)) < 0l)) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483649u, ulong((((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + ((((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)) + 1l))));
                return;
            }
        }
        if (((((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + ((((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)) + 1l)) >= 1048576l)) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483649u, ulong((((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + ((((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)) + 1l))));
                return;
            }
        }
        const float v611 = b_b0[v608];
        v612 = v611;
        v613 = v609;
        v615 = 0.0f;
        const bool v616 = (v545 <= v615);
        const bool v617 = v616;
        if (v617) {
            v618 = 8388608.0f;
            v619 = v618;
        } else {
            const float v620 = (v612 - v554);
            const float v621 = v620;
            const float v622 = (v621 * v545);
            const float v623 = v622;
            v624 = 0.0f;
            v625 = v623;
            v626 = v624;
            const bool v627 = (v625 < v626);
            const bool v628 = v627;
            const bool v630 = (v625 > v613);
            const bool v631 = v630;
            const float v629 = (v628 ? v626 : (v631 ? v613 : v625));
            v632 = 8388608.0f;
            const float v633 = (v629 + v632);
            const float v634 = v633;
            v619 = v634;
        }
        v635 = v619;
        const uint v636 = as_type<uint>(v635);
        v637 = ((ulong)v636);
        const long v638 = ((long)v637);
        v639 = v638;
        const long v640 = (v639 & 63l);
        const long v641 = v640;
        const long v642 = v641;
        v643 = v642;
        const long v651 = (((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + ((((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)) + 2l));
        v652 = 63.0f;
        if (((((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + ((((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)) + 2l)) < 0l)) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483649u, ulong((((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + ((((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)) + 2l))));
                return;
            }
        }
        if (((((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + ((((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)) + 2l)) >= 1048576l)) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483649u, ulong((((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + ((((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)) + 2l))));
                return;
            }
        }
        const float v654 = b_b0[v651];
        v655 = v654;
        v656 = v652;
        v658 = 0.0f;
        const bool v659 = (v545 <= v658);
        const bool v660 = v659;
        if (v660) {
            v661 = 8388608.0f;
            v662 = v661;
        } else {
            const float v663 = (v655 - v554);
            const float v664 = v663;
            const float v665 = (v664 * v545);
            const float v666 = v665;
            v667 = 0.0f;
            v668 = v666;
            v669 = v667;
            const bool v670 = (v668 < v669);
            const bool v671 = v670;
            const bool v673 = (v668 > v656);
            const bool v674 = v673;
            const float v672 = (v671 ? v669 : (v674 ? v656 : v668));
            v675 = 8388608.0f;
            const float v676 = (v672 + v675);
            const float v677 = v676;
            v662 = v677;
        }
        v678 = v662;
        const uint v679 = as_type<uint>(v678);
        v680 = ((ulong)v679);
        const long v681 = ((long)v680);
        v682 = v681;
        const long v683 = (v682 & 63l);
        const long v684 = v683;
        const long v685 = v684;
        v686 = v685;
        const long v694 = (((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + ((((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)) + 3l));
        v695 = 63.0f;
        if (((((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + ((((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)) + 3l)) < 0l)) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483649u, ulong((((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + ((((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)) + 3l))));
                return;
            }
        }
        if (((((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + ((((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)) + 3l)) >= 1048576l)) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483649u, ulong((((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + ((((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)) + 3l))));
                return;
            }
        }
        const float v697 = b_b0[v694];
        v698 = v697;
        v699 = v695;
        v701 = 0.0f;
        const bool v702 = (v545 <= v701);
        const bool v703 = v702;
        if (v703) {
            v704 = 8388608.0f;
            v705 = v704;
        } else {
            const float v706 = (v698 - v554);
            const float v707 = v706;
            const float v708 = (v707 * v545);
            const float v709 = v708;
            v710 = 0.0f;
            v711 = v709;
            v712 = v710;
            const bool v713 = (v711 < v712);
            const bool v714 = v713;
            const bool v716 = (v711 > v699);
            const bool v717 = v716;
            const float v715 = (v714 ? v712 : (v717 ? v699 : v711));
            v718 = 8388608.0f;
            const float v719 = (v715 + v718);
            const float v720 = v719;
            v705 = v720;
        }
        v721 = v705;
        const uint v722 = as_type<uint>(v721);
        v723 = ((ulong)v722);
        const long v724 = ((long)v723);
        v725 = v724;
        const long v726 = (v725 & 63l);
        const long v727 = v726;
        const long v728 = v727;
        v729 = v728;
        const long v737 = (((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + ((((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)) + 4l));
        v738 = 63.0f;
        if (((((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + ((((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)) + 4l)) < 0l)) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483649u, ulong((((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + ((((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)) + 4l))));
                return;
            }
        }
        if (((((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + ((((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)) + 4l)) >= 1048576l)) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483649u, ulong((((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + ((((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)) + 4l))));
                return;
            }
        }
        const float v740 = b_b0[v737];
        v741 = v740;
        v742 = v738;
        v744 = 0.0f;
        const bool v745 = (v545 <= v744);
        const bool v746 = v745;
        if (v746) {
            v747 = 8388608.0f;
            v748 = v747;
        } else {
            const float v749 = (v741 - v554);
            const float v750 = v749;
            const float v751 = (v750 * v545);
            const float v752 = v751;
            v753 = 0.0f;
            v754 = v752;
            v755 = v753;
            const bool v756 = (v754 < v755);
            const bool v757 = v756;
            const bool v759 = (v754 > v742);
            const bool v760 = v759;
            const float v758 = (v757 ? v755 : (v760 ? v742 : v754));
            v761 = 8388608.0f;
            const float v762 = (v758 + v761);
            const float v763 = v762;
            v748 = v763;
        }
        v764 = v748;
        const uint v765 = as_type<uint>(v764);
        v766 = ((ulong)v765);
        const long v767 = ((long)v766);
        v768 = v767;
        const long v769 = (v768 & 63l);
        const long v770 = v769;
        const long v771 = v770;
        v772 = v771;
        const long v780 = (((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + ((((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)) + 5l));
        v781 = 63.0f;
        if (((((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + ((((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)) + 5l)) < 0l)) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483649u, ulong((((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + ((((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)) + 5l))));
                return;
            }
        }
        if (((((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + ((((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)) + 5l)) >= 1048576l)) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483649u, ulong((((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[3]))) + ((((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)16l)) + ((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) * 5l)) + 5l))));
                return;
            }
        }
        const float v783 = b_b0[v780];
        v784 = v783;
        v785 = v781;
        v787 = 0.0f;
        const bool v788 = (v545 <= v787);
        const bool v789 = v788;
        if (v789) {
            v790 = 8388608.0f;
            v791 = v790;
        } else {
            const float v792 = (v784 - v554);
            const float v793 = v792;
            const float v794 = (v793 * v545);
            const float v795 = v794;
            v796 = 0.0f;
            v797 = v795;
            v798 = v796;
            const bool v799 = (v797 < v798);
            const bool v800 = v799;
            const bool v802 = (v797 > v785);
            const bool v803 = v802;
            const float v801 = (v800 ? v798 : (v803 ? v785 : v797));
            v804 = 8388608.0f;
            const float v805 = (v801 + v804);
            const float v806 = v805;
            v791 = v806;
        }
        v807 = v791;
        const uint v808 = as_type<uint>(v807);
        v809 = ((ulong)v808);
        const long v810 = ((long)v809);
        v811 = v810;
        const long v812 = (v811 & 63l);
        const long v813 = v812;
        const long v814 = v813;
        v815 = v814;
        if (((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) == 0l)) {
            const ulong v820 = ((ulong)v643);
            v821 = v820;
            const uint v825 = ((uint)v821 << 6);
            const ulong v826 = ((ulong)v825);
            const long v827 = ((long)v826);
            v828 = v827;
            const long v829 = v828;
            const long v830 = (v600 | v829);
            const long v831 = v830;
            const ulong v834 = ((ulong)v686);
            v835 = v834;
            const uint v839 = ((uint)v835 << 12);
            const ulong v840 = ((ulong)v839);
            const long v841 = ((long)v840);
            v842 = v841;
            const long v843 = v842;
            const long v844 = (v831 | v843);
            const long v845 = v844;
            const ulong v848 = ((ulong)v729);
            v849 = v848;
            const uint v853 = ((uint)v849 << 18);
            const ulong v854 = ((ulong)v853);
            const long v855 = ((long)v854);
            v856 = v855;
            const long v857 = v856;
            const long v858 = (v845 | v857);
            const long v859 = v858;
            const ulong v862 = ((ulong)v772);
            v863 = v862;
            const uint v867 = ((uint)v863 << 24);
            const ulong v868 = ((ulong)v867);
            const long v869 = ((long)v868);
            v870 = v869;
            const long v871 = v870;
            const long v872 = (v859 | v871);
            const long v873 = v872;
            const long v875 = (v815 & 3l);
            const long v876 = v875;
            v878 = v876;
            const ulong v880 = ((ulong)v878);
            v881 = v880;
            const uint v885 = ((uint)v881 << 30);
            const ulong v886 = ((ulong)v885);
            const long v887 = ((long)v886);
            v888 = v887;
            const long v889 = v888;
            const long v890 = (v873 | v889);
            const long v891 = v890;
            v892 = v891;
        } else {
            if (((((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7])))) - ((long)((uint)((long)(((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))) / 3u)) * (uint)3l))) == 1l)) {
                const ulong v897 = ((ulong)v600);
                v898 = v897;
                const ulong v902 = ((ulong)((uint)v898 >> 2));
                const ulong v903 = v902;
                const long v904 = ((long)v903);
                v905 = v904;
                const long v906 = v905;
                const ulong v909 = ((ulong)v643);
                v910 = v909;
                const uint v914 = ((uint)v910 << 4);
                const ulong v915 = ((ulong)v914);
                const long v916 = ((long)v915);
                v917 = v916;
                const long v918 = v917;
                const long v919 = (v906 | v918);
                const long v920 = v919;
                const ulong v923 = ((ulong)v686);
                v924 = v923;
                const uint v928 = ((uint)v924 << 10);
                const ulong v929 = ((ulong)v928);
                const long v930 = ((long)v929);
                v931 = v930;
                const long v932 = v931;
                const long v933 = (v920 | v932);
                const long v934 = v933;
                const ulong v937 = ((ulong)v729);
                v938 = v937;
                const uint v942 = ((uint)v938 << 16);
                const ulong v943 = ((ulong)v942);
                const long v944 = ((long)v943);
                v945 = v944;
                const long v946 = v945;
                const long v947 = (v934 | v946);
                const long v948 = v947;
                const ulong v951 = ((ulong)v772);
                v952 = v951;
                const uint v956 = ((uint)v952 << 22);
                const ulong v957 = ((ulong)v956);
                const long v958 = ((long)v957);
                v959 = v958;
                const long v960 = v959;
                const long v961 = (v948 | v960);
                const long v962 = v961;
                const long v964 = (v815 & 15l);
                const long v965 = v964;
                v967 = v965;
                const ulong v969 = ((ulong)v967);
                v970 = v969;
                const uint v974 = ((uint)v970 << 28);
                const ulong v975 = ((ulong)v974);
                const long v976 = ((long)v975);
                v977 = v976;
                const long v978 = v977;
                const long v979 = (v962 | v978);
                const long v980 = v979;
                v892 = v980;
            } else {
                const ulong v983 = ((ulong)v600);
                v984 = v983;
                const ulong v988 = ((ulong)((uint)v984 >> 4));
                const ulong v989 = v988;
                const long v990 = ((long)v989);
                v991 = v990;
                const long v992 = v991;
                const ulong v995 = ((ulong)v643);
                v996 = v995;
                const uint v1000 = ((uint)v996 << 2);
                const ulong v1001 = ((ulong)v1000);
                const long v1002 = ((long)v1001);
                v1003 = v1002;
                const long v1004 = v1003;
                const long v1005 = (v992 | v1004);
                const long v1006 = v1005;
                const ulong v1009 = ((ulong)v686);
                v1010 = v1009;
                const uint v1014 = ((uint)v1010 << 8);
                const ulong v1015 = ((ulong)v1014);
                const long v1016 = ((long)v1015);
                v1017 = v1016;
                const long v1018 = v1017;
                const long v1019 = (v1006 | v1018);
                const long v1020 = v1019;
                const ulong v1023 = ((ulong)v729);
                v1024 = v1023;
                const uint v1028 = ((uint)v1024 << 14);
                const ulong v1029 = ((ulong)v1028);
                const long v1030 = ((long)v1029);
                v1031 = v1030;
                const long v1032 = v1031;
                const long v1033 = (v1020 | v1032);
                const long v1034 = v1033;
                const ulong v1037 = ((ulong)v772);
                v1038 = v1037;
                const uint v1042 = ((uint)v1038 << 20);
                const ulong v1043 = ((ulong)v1042);
                const long v1044 = ((long)v1043);
                v1045 = v1044;
                const long v1046 = v1045;
                const long v1047 = (v1034 | v1046);
                const long v1048 = v1047;
                const ulong v1051 = ((ulong)v815);
                v1052 = v1051;
                const uint v1056 = ((uint)v1052 << 26);
                const ulong v1057 = ((ulong)v1056);
                const long v1058 = ((long)v1057);
                v1059 = v1058;
                const long v1060 = v1059;
                const long v1061 = (v1048 | v1060);
                const long v1062 = v1061;
                v892 = v1062;
            }
        }
        v128 = v892;
        const long v1068 = ((long)((uint)((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) / ((uint)((long)((constant uint*)k_stage)[7])))) * (uint)((long)((constant uint*)k_stage)[7]))) + (uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) % ((uint)((long)((constant uint*)k_stage)[7]))))));
        b_b3[v1068] = (uint)((uint)v128);
        return;
    }
}

kernel void parameters(
    device const float* b_b0 [[buffer(0)]],
    device float* b_b1 [[buffer(1)]],
    device float* b_b2 [[buffer(2)]],
    constant uint2* k_stage [[buffer(3)]],
    device atomic_uint* kir_fault [[buffer(4)]],
    uint3 kir_tid [[thread_position_in_threadgroup]],
    uint3 kir_gid [[threadgroup_position_in_grid]],
    uint3 kir_gsz [[threads_per_threadgroup]],
    uint kir_sl [[thread_index_in_simdgroup]])
{
    const ulong kir_global_lane_x = (ulong)kir_gid.x * (ulong)kir_gsz.x + (ulong)kir_tid.x;
    long v90;
    float v94;
    float v95;
    float v101;
    long v106;
    float v114;
    float v115;
    long v118;
    long v123;
    long v124;
    float v134;
    float v189;
    ulong v193;
    long v195;
    long v196;
    ulong v198;
    long v203;
    long v207;
    long v208;
    long v211;
    long v214;
    long v215;
    ulong v220;
    float v222;
    float v230;
    float v231;
    float v236;
    float v237;
    float v238;
    ulong v242;
    long v244;
    long v245;
    ulong v247;
    long v252;
    long v256;
    long v257;
    long v260;
    long v263;
    long v264;
    ulong v269;
    float v271;
    if ((((ulong)kir_global_lane_x) >= ((ulong)((uint)((ulong)((long)((constant uint*)k_stage)[5])) * (uint)((ulong)((long)((constant uint*)k_stage)[6])))))) {
        return;
    } else {
        v90 = ((long)(((uint)((long)((ulong)kir_global_lane_x))) >> 3u));
        v94 = 255.0f;
        v95 = v94;
        v101 = 63.0f;
        v95 = v101;
        v106 = ((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(7))) * (uint)32l));
        const long v109 = ((long)((uint)v90 * (uint)((long)((constant uint*)k_stage)[4])));
        const long v110 = v109;
        const long v111 = ((long)((uint)v110 + (uint)v106));
        const long v112 = v111;
        const float v113 = b_b0[v112];
        v114 = v113;
        v115 = v114;
        v118 = 0l;
        while (true) {
            const bool v121 = (v118 < 32l);
            const bool v122 = v121;
            if (v122) {
                v123 = v118;
                v124 = v123;
                const long v125 = ((long)((uint)v106 + (uint)v124));
                const long v126 = v125;
                const long v129 = ((long)((uint)v90 * (uint)((long)((constant uint*)k_stage)[4])));
                const long v130 = v129;
                const long v131 = ((long)((uint)v130 + (uint)v126));
                const long v132 = v131;
                const float v133 = b_b0[v132];
                v134 = v133;
                const bool v135 = (v134 < v114);
                const bool v136 = v135;
                if (v136) {
                    v114 = v134;
                }
                const bool v137 = (v134 > v115);
                const bool v138 = v137;
                if (v138) {
                    v115 = v134;
                }
                const long v139 = ((long)((uint)v118 + (uint)1l));
                const long v140 = v139;
                v118 = v140;
            } else {
                break;
            }
        }
        v189 = v114;
        const uint v192 = as_type<uint>(v114);
        v193 = ((ulong)v192);
        const long v194 = ((long)v193);
        v195 = v194;
        if (((v195 < 0l) || (v195 > 4294967295l))) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483650u, 0ul);
                return;
            }
        }
        v196 = v195;
        const ulong v197 = ((ulong)v196);
        v198 = v197;
        const ulong v200 = ((ulong)((uint)v198 >> 16));
        const ulong v201 = v200;
        const long v202 = ((long)v201);
        v203 = v202;
        const long v205 = (v203 & 1l);
        const long v206 = v205;
        v207 = v206;
        v208 = v196;
        const long v209 = (v208 + 32767l);
        const long v210 = v209;
        v211 = v207;
        const long v212 = (v210 + v211);
        const long v213 = v212;
        if (((v213 < 0l) || (v213 > 4294967295l))) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483650u, 0ul);
                return;
            }
        }
        v214 = v213;
        v215 = v214;
        const long v217 = (v215 & 4294901760l);
        const long v218 = v217;
        const ulong v219 = ((ulong)v218);
        v220 = v219;
        const float v221 = as_type<float>(((uint)v220));
        v222 = v221;
        v189 = v222;
        const float v228 = (v115 - v189);
        const float v229 = v228;
        v230 = v229;
        v231 = 0.0f;
        const bool v232 = (v230 > v231);
        const bool v233 = v232;
        if (v233) {
            const float v234 = (v230 / v95);
            const float v235 = v234;
            v236 = v235;
        } else {
            v237 = 0.0f;
            v236 = v237;
        }
        v238 = v236;
        const uint v241 = as_type<uint>(v236);
        v242 = ((ulong)v241);
        const long v243 = ((long)v242);
        v244 = v243;
        if (((v244 < 0l) || (v244 > 4294967295l))) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483650u, 0ul);
                return;
            }
        }
        v245 = v244;
        const ulong v246 = ((ulong)v245);
        v247 = v246;
        const ulong v249 = ((ulong)((uint)v247 >> 16));
        const ulong v250 = v249;
        const long v251 = ((long)v250);
        v252 = v251;
        const long v254 = (v252 & 1l);
        const long v255 = v254;
        v256 = v255;
        v257 = v245;
        const long v258 = (v257 + 32767l);
        const long v259 = v258;
        v260 = v256;
        const long v261 = (v259 + v260);
        const long v262 = v261;
        if (((v262 < 0l) || (v262 > 4294967295l))) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483650u, 0ul);
                return;
            }
        }
        v263 = v262;
        v264 = v263;
        const long v266 = (v264 & 4294901760l);
        const long v267 = v266;
        const ulong v268 = ((ulong)v267);
        v269 = v268;
        const float v270 = as_type<float>(((uint)v269));
        v271 = v270;
        v238 = v271;
        const long v279 = ((long)((uint)v90 * (uint)((long)((constant uint*)k_stage)[6])));
        const long v280 = v279;
        const long v281 = ((long)((uint)v280 + (uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(7)))));
        const long v282 = v281;
        b_b1[v282] = v238;
        const long v285 = ((long)((uint)v90 * (uint)((long)((constant uint*)k_stage)[6])));
        const long v286 = v285;
        const long v287 = ((long)((uint)v286 + (uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(7)))));
        const long v288 = v287;
        b_b2[v288] = v189;
        return;
    }
}
