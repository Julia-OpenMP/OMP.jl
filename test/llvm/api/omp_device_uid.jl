# Translated to Julia from openmp/runtime/test/api/omp_device_uid.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

function test_omp_device_uid(device_num)
    device_uid = omp_get_uid_from_device(device_num)
    if device_uid == C_NULL
        return 0
    end

    device_num_from_uid = omp_get_device_from_uid(device_uid)
    if device_num_from_uid != device_num
        return 0
    end

    if device_num == omp_get_initial_device()
        return 1
    end

    success = 1

    # Note that the following code may be executed on the host if the host is the
    # device
    @pragma "omp target map(tofrom: success) device(device_num)" begin
        local device_num = omp_get_device_num()

        # omp_get_uid_from_device() in the device runtime is a dummy function
        # returning NULL
        local device_uid = omp_get_uid_from_device(device_num)

        # omp_get_device_from_uid() in the device runtime is a dummy function
        # returning omp_invalid_device.
        local device_num_from_uid = omp_get_device_from_uid(device_uid)

        # Depending on whether we're executing on the device or the host, we either
        # got NULL as the device UID or the correct device UID.  Consequently,
        # omp_get_device_from_uid() either returned omp_invalid_device or the
        # correct device number (aka omp_get_initial_device()).
        if device_uid != C_NULL ? device_num_from_uid != device_num :
                                  device_num_from_uid != omp_invalid_device
            success = 0
        end
    end

    return success
end

function main()
    num_devices = omp_get_num_devices()
    num_failed = 0
    # (also test initial device aka num_devices)
    for i in 0:num_devices
        if test_omp_device_uid(i) == 0
            num_failed += 1
        end
    end
    if num_failed != 0
        return 1
    end
    return 0
end

@test main() == 0
