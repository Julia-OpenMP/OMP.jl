# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/interop-routines-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    interop = omp_interop_none

    @test omp_irc_no_value == 1
    @test omp_irc_success == 0
    @test omp_irc_empty == -1
    @test omp_irc_out_of_range == -2
    @test omp_irc_type_int == -3
    @test omp_irc_type_ptr == -4
    @test omp_irc_type_str == -5
    @test omp_irc_other == -6

    # Check values, including invalid values.
    for rc in Integer(omp_irc_other)-1:Integer(omp_irc_no_value)+1
        ret_code3 = omp_interop_rc_t(rc)
        msg = omp_get_interop_rc_desc(interop, ret_code3)
        if ret_code3 < omp_irc_other || ret_code3 > omp_irc_no_value
            # Assume NULL for an invalid value.
            @test msg == C_NULL
        elseif ret_code3 == omp_irc_other
            # Likely not to exist in an implementation; esp. not for
            # omp_interop_none. Thus, expect NULL.
            # In GCC, it is used on the device side, only, to complain about
            # omp_get_interop_{int,ptr,str} usage.
            @test msg == C_NULL
        else
            # Assume that omp_get_interop_rc_desc handles all of those and
            # not only omp_irc_empty (and possibly omp_irc_out_of_range),
            # which do occur for omp_interop_none.
            @test msg != C_NULL && length(unsafe_string(msg)) > 5  # Some sensible message.
        end
    end

    @test omp_ifr_last >= omp_ifr_hsa

    for k in Integer(omp_ifr_cuda):Integer(omp_ifr_last)
        fr = omp_interop_fr_t(k)
        # Expect the id values from the additional-definition document.
        if fr == omp_ifr_cuda
            @test fr == 1
        elseif fr == omp_ifr_cuda_driver
            @test fr == 2
        elseif fr == omp_ifr_opencl
            @test fr == 3
        elseif fr == omp_ifr_sycl
            @test fr == 4
        elseif fr == omp_ifr_hip
            @test fr == 5
        elseif fr == omp_ifr_level_zero
            @test fr == 6
        elseif fr == omp_ifr_hsa
            @test fr == 7
        else
            # Valid, but unexpected to have more interop types.
            @test false
        end
    end

    @test omp_ipr_first <= omp_ipr_targetsync &&
          omp_get_num_interop_properties(interop) > Integer(omp_ipr_fr_id)

    ret_code = Ref{omp_interop_rc_t}()
    for k in Integer(omp_ipr_first):omp_get_num_interop_properties(interop)-1
        ipr = omp_interop_property_t(k)
        # As interop == omp_interop_none, NULL is permissible;
        # nonetheless, require != NULL for the GCC implementation.
        name = omp_get_interop_name(interop, ipr)
        @test name != C_NULL
        if ipr == omp_ipr_fr_id
            @test ipr == -1 && unsafe_string(name) == "fr_id"
        elseif ipr == omp_ipr_fr_name
            @test ipr == -2 && unsafe_string(name) == "fr_name"
        elseif ipr == omp_ipr_vendor
            @test ipr == -3 && unsafe_string(name) == "vendor"
        elseif ipr == omp_ipr_vendor_name
            @test ipr == -4 && unsafe_string(name) == "vendor_name"
        elseif ipr == omp_ipr_device_num
            @test ipr == -5 && unsafe_string(name) == "device_num"
        elseif ipr == omp_ipr_platform
            @test ipr == -6 && unsafe_string(name) == "platform"
        elseif ipr == omp_ipr_device
            @test ipr == -7 && unsafe_string(name) == "device"
        elseif ipr == omp_ipr_device_context
            @test ipr == -8 && unsafe_string(name) == "device_context"
        elseif ipr == omp_ipr_targetsync
            @test ipr == -9 && unsafe_string(name) == "targetsync"
        else
            # Valid, but unexpected to have more interop types,
            # especially not for interop == omp_interop_none.
            @test false
        end

        # As interop == omp_interop_none, expect NULL.
        @test omp_get_interop_type_desc(interop, ipr) == C_NULL

        ret_code[] = omp_irc_success
        ival = omp_get_interop_int(interop, ipr, ret_code)
        @test ret_code[] == omp_irc_empty  # As interop == omp_interop_none.
        @test ival == 0  # Implementation choice.
        err = omp_get_interop_rc_desc(interop, ret_code[])
        @test err != C_NULL && length(unsafe_string(err)) > 5  # Some sensible message.
        @test unsafe_string(err) == "provided interoperability object is equal to " *
                                    "omp_interop_none"  # GCC implementation choice.
        ival4 = omp_get_interop_int(interop, ipr, C_NULL)
        @test ival4 == ival

        ret_code[] = omp_irc_success
        ptr = omp_get_interop_ptr(interop, ipr, ret_code)
        @test ret_code[] == omp_irc_empty  # As interop == omp_interop_none.
        @test ptr == C_NULL  # Obvious implementation choice.
        err = omp_get_interop_rc_desc(interop, ret_code[])
        @test err != C_NULL && length(unsafe_string(err)) > 5  # Some sensible message.
        @test unsafe_string(err) == "provided interoperability object is equal to " *
                                    "omp_interop_none"  # GCC implementation choice.
        ptr4 = omp_get_interop_ptr(interop, ipr, C_NULL)
        @test ptr4 == ptr

        ret_code[] = omp_irc_success
        str = omp_get_interop_str(interop, ipr, ret_code)
        @test ret_code[] == omp_irc_empty  # As interop == omp_interop_none.
        @test str == C_NULL  # Obvious implementation choice.
        err = omp_get_interop_rc_desc(interop, ret_code[])
        @test err != C_NULL && length(unsafe_string(err)) > 5  # Some sensible message.
        @test unsafe_string(err) == "provided interoperability object is equal to " *
                                    "omp_interop_none"  # GCC implementation choice.
        str4 = omp_get_interop_str(interop, ipr, C_NULL)
        @test str4 == str
    end

    # Invalid ipr.
    # Valid are either omp_irc_empty (due to omp_interop_none) or
    # omp_irc_out_of_range; assume omp_irc_out_of_range with GCC.

    ret_code2 = Ref{omp_interop_rc_t}()

    # omp_ipr_targetsync-1, i.e < lower bound.

    ret_code2[] = omp_irc_success
    ival2 = omp_get_interop_int(interop,
                                omp_interop_property_t(Integer(omp_ipr_targetsync) - 1), ret_code2)
    @test ret_code2[] == omp_irc_out_of_range
    @test ival2 == 0  # Implementation choice.
    err2 = omp_get_interop_rc_desc(interop, ret_code2[])
    @test err2 != C_NULL && length(unsafe_string(err2)) > 5  # Some sensible message.
    # GCC implementation choice.
    @test unsafe_string(err2) == "property ID is out of range"
    ival5 = omp_get_interop_int(interop,
                                omp_interop_property_t(Integer(omp_ipr_targetsync) - 1), C_NULL)
    @test ival5 == ival2

    ret_code2[] = omp_irc_success
    ptr2 = omp_get_interop_ptr(interop,
                               omp_interop_property_t(Integer(omp_ipr_targetsync) - 1), ret_code2)
    @test ret_code2[] == omp_irc_out_of_range
    @test ptr2 == C_NULL  # Obvious implementation choice.
    err2 = omp_get_interop_rc_desc(interop, ret_code2[])
    @test err2 != C_NULL && length(unsafe_string(err2)) > 5  # Some sensible message.
    # GCC implementation choice.
    @test unsafe_string(err2) == "property ID is out of range"
    ptr5 = omp_get_interop_ptr(interop,
                               omp_interop_property_t(Integer(omp_ipr_targetsync) - 1), C_NULL)
    @test ptr5 == ptr2

    ret_code2[] = omp_irc_success
    str2 = omp_get_interop_str(interop,
                               omp_interop_property_t(Integer(omp_ipr_targetsync) - 1), ret_code2)
    @test ret_code2[] == omp_irc_out_of_range
    @test str2 == C_NULL  # Obvious implementation choice.
    err2 = omp_get_interop_rc_desc(interop, ret_code2[])
    @test err2 != C_NULL && length(unsafe_string(err2)) > 5  # Some sensible message.
    # GCC implementation choice.
    @test unsafe_string(err2) == "property ID is out of range"
    str5 = omp_get_interop_str(interop,
                               omp_interop_property_t(Integer(omp_ipr_targetsync) - 1), C_NULL)
    @test str2 == str5

    # omp_get_num_interop_properties (), i.e > upper bound.

    ret_code2[] = omp_irc_success
    ival2 = omp_get_interop_int(interop,
                                omp_interop_property_t(omp_get_num_interop_properties(interop)),
                                ret_code2)
    @test ret_code2[] == omp_irc_out_of_range
    @test ival2 == 0  # Implementation choice.
    err2 = omp_get_interop_rc_desc(interop, ret_code2[])
    @test err2 != C_NULL && length(unsafe_string(err2)) > 5  # Some sensible message.
    # GCC implementation choice.
    @test unsafe_string(err2) == "property ID is out of range"

    ret_code2[] = omp_irc_success
    ptr2 = omp_get_interop_ptr(interop,
                               omp_interop_property_t(omp_get_num_interop_properties(interop)),
                               ret_code2)
    @test ret_code2[] == omp_irc_out_of_range
    @test ptr2 == C_NULL  # Obvious implementation choice.
    err2 = omp_get_interop_rc_desc(interop, ret_code2[])
    @test err2 != C_NULL && length(unsafe_string(err2)) > 5  # Some sensible message.
    # GCC implementation choice.
    @test unsafe_string(err2) == "property ID is out of range"

    ret_code2[] = omp_irc_success
    str2 = omp_get_interop_str(interop,
                               omp_interop_property_t(omp_get_num_interop_properties(interop)),
                               ret_code2)
    @test ret_code2[] == omp_irc_out_of_range
    @test str2 == C_NULL  # Obvious implementation choice.
    err2 = omp_get_interop_rc_desc(interop, ret_code2[])
    @test err2 != C_NULL && length(unsafe_string(err2)) > 5  # Some sensible message.
    # GCC implementation choice.
    @test unsafe_string(err2) == "property ID is out of range"
end

main()
