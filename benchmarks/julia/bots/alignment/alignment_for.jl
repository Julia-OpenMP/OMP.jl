# BOTS alignment (for version): port of bots/omp-tasks/alignment/alignment_for/{alignment.c,app-desc.h} (GPL-2.0-or-later)
include(joinpath(@__DIR__, "alignment.jl"))

function pairalign()
    maxres = get_matrix(gon250mt, def_aa_xref, 10)
    maxres == 0 && return -1
    @bots_message("Start aligning ")
    ws = [Workspace() for _ in 1:omp_get_max_threads()]  # per thread: tasks have no scheduling point
    @pragma "omp parallel" begin
        @pragma "omp for schedule(dynamic) private(i, n, si, sj, len1, m)" for si in 0:nseqs-1
            n = seqlen_array[si+1]
            len1 = 0
            for i in 1:n
                c = seq_array[si+1][i]
                c != gap_pos1 && c != gap_pos2 && (len1 += 1)
            end
            for sj in si+1:nseqs-1
                m = seqlen_array[sj+1]
                if n == 0 || m == 0
                    bench_output[si*nseqs+sj+1] = 1
                else
                    @pragma "omp task untied private(i, gg, len2, mm_score) firstprivate(m, n, si, sj, len1) shared(nseqs, bench_output, seqlen_array, seq_array, gap_pos1, gap_pos2, pw_ge_penalty, pw_go_penalty, mat_avscore)" begin
                        w = ws[omp_get_thread_num()+1]
                        len2 = 0
                        for i in 1:m
                            c = seq_array[sj+1][i]
                            c != gap_pos1 && c != gap_pos2 && (len2 += 1)
                        end
                        if dnaFlag
                            g = trunc(Int, 2 * INT_SCALE * pw_go_penalty * gap_open_scale)
                            gh = trunc(Int, INT_SCALE * pw_ge_penalty * gap_extend_scale)
                        else
                            gg = pw_go_penalty + log(Float64(min(n, m)))
                            g = trunc(Int, mat_avscore <= 0 ? 2 * INT_SCALE * gg : 2 * mat_avscore * gg * gap_open_scale)
                            gh = trunc(Int, INT_SCALE * pw_ge_penalty)
                        end
                        seq1 = si + 1
                        seq2 = sj + 1
                        se1, se2, maxscore = forward_pass(seq_array[seq1], seq_array[seq2], n, m, g, gh, w)
                        sb1, sb2 = reverse_pass(seq_array[seq1], seq_array[seq2], se1, se2, maxscore, g, gh, w)
                        w.print_ptr = 1
                        w.last_print = 0
                        diff(sb1 - 1, sb2 - 1, se1 - sb1 + 1, se2 - sb2 + 1, 0, 0, w, seq1, seq2, g, gh)
                        mm_score = tracepath(sb1, sb2, w, seq1, seq2)
                        if len1 == 0 || len2 == 0
                            mm_score = 0.0
                        else
                            mm_score /= Float64(min(len1, len2))
                        end
                        bench_output[si*nseqs+sj+1] = trunc(Cint, mm_score)
                    end
                end
            end
        end
    end
    @bots_message(" completed!\n")
    return 0
end

main(args) = bots_main(args; name = "Protein alignment (For version)", kernel = pairalign, ALIGNMENT_APP...)

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
