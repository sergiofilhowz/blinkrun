// How big structures are, where they may begin, and where their fields lie: what Swift fills C reads, and the other way.
// The `.out` is from Apple's clang on a Mac, for arm64, which an iPhone has too.
#include <stddef.h>
#include <stdio.h>
#include <sys/types.h>
#include <dirent.h>
#include <dlfcn.h>
#include <fcntl.h>
#include <fenv.h>
#include <fts.h>
#include <getopt.h>
#include <grp.h>
#include <ifaddrs.h>
#include <locale.h>
#include <net/if.h>
#include <netdb.h>
#include <netinet/in.h>
#include <netinet/ip.h>
#include <netinet/tcp.h>
#include <netinet/udp.h>
#include <os/lock.h>
#include <poll.h>
#include <pthread.h>
#include <pwd.h>
#include <setjmp.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/mount.h>
#include <sys/resource.h>
#include <sys/select.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/statvfs.h>
#include <sys/time.h>
#include <sys/uio.h>
#include <sys/un.h>
#include <sys/utsname.h>
#include <termios.h>
#include <time.h>
#include <wchar.h>
#include <wctype.h>
#define T(t) printf("%s %zu %zu\n", #t, sizeof(t), _Alignof(t))
#define F(t, f) printf(" %s %zu %zu", #f, offsetof(t, f), sizeof(((t *)0)->f))

int main(void) {
    T(struct dirent);
    F(struct dirent, d_ino); F(struct dirent, d_seekoff); F(struct dirent, d_reclen); F(struct dirent, d_namlen);
    F(struct dirent, d_type); F(struct dirent, d_name);
    puts("");
    T(Dl_info);
    F(Dl_info, dli_fname); F(Dl_info, dli_fbase); F(Dl_info, dli_sname); F(Dl_info, dli_saddr);
    puts("");
    T(struct flock);
    F(struct flock, l_start); F(struct flock, l_len); F(struct flock, l_pid); F(struct flock, l_type);
    F(struct flock, l_whence);
    puts("");
    T(fstore_t);
    F(fstore_t, fst_flags); F(fstore_t, fst_posmode); F(fstore_t, fst_offset); F(fstore_t, fst_length);
    F(fstore_t, fst_bytesalloc);
    puts("");
    T(struct radvisory);
    F(struct radvisory, ra_offset); F(struct radvisory, ra_count);
    puts("");
    T(fenv_t);
    T(fexcept_t);
    T(FTSENT);
    F(FTSENT, fts_cycle); F(FTSENT, fts_parent); F(FTSENT, fts_link); F(FTSENT, fts_number);
    F(FTSENT, fts_pointer); F(FTSENT, fts_accpath); F(FTSENT, fts_path); F(FTSENT, fts_errno);
    F(FTSENT, fts_symfd); F(FTSENT, fts_pathlen); F(FTSENT, fts_namelen); F(FTSENT, fts_ino);
    F(FTSENT, fts_dev); F(FTSENT, fts_nlink); F(FTSENT, fts_level); F(FTSENT, fts_info);
    F(FTSENT, fts_flags); F(FTSENT, fts_instr); F(FTSENT, fts_statp); F(FTSENT, fts_name);
    puts("");
    T(FTS);
    F(FTS, fts_cur); F(FTS, fts_child); F(FTS, fts_array); F(FTS, fts_dev);
    F(FTS, fts_path); F(FTS, fts_rfd); F(FTS, fts_pathlen); F(FTS, fts_nitems);
    F(FTS, fts_compar); F(FTS, fts_options);
    puts("");
    T(struct option);
    F(struct option, name); F(struct option, has_arg); F(struct option, flag); F(struct option, val);
    puts("");
    T(struct group);
    F(struct group, gr_name); F(struct group, gr_passwd); F(struct group, gr_gid); F(struct group, gr_mem);
    puts("");
    T(struct ifaddrs);
    F(struct ifaddrs, ifa_next); F(struct ifaddrs, ifa_name); F(struct ifaddrs, ifa_flags); F(struct ifaddrs, ifa_addr);
    F(struct ifaddrs, ifa_netmask); F(struct ifaddrs, ifa_dstaddr); F(struct ifaddrs, ifa_data);
    puts("");
    T(struct lconv);
    F(struct lconv, decimal_point); F(struct lconv, thousands_sep); F(struct lconv, grouping); F(struct lconv, int_curr_symbol);
    F(struct lconv, currency_symbol); F(struct lconv, mon_decimal_point); F(struct lconv, mon_thousands_sep); F(struct lconv, mon_grouping);
    F(struct lconv, positive_sign); F(struct lconv, negative_sign); F(struct lconv, int_frac_digits); F(struct lconv, frac_digits);
    F(struct lconv, p_cs_precedes); F(struct lconv, p_sep_by_space); F(struct lconv, n_cs_precedes); F(struct lconv, n_sep_by_space);
    F(struct lconv, p_sign_posn); F(struct lconv, n_sign_posn); F(struct lconv, int_p_cs_precedes); F(struct lconv, int_n_cs_precedes);
    F(struct lconv, int_p_sep_by_space); F(struct lconv, int_n_sep_by_space); F(struct lconv, int_p_sign_posn); F(struct lconv, int_n_sign_posn);
    puts("");
    T(struct if_nameindex);
    F(struct if_nameindex, if_index); F(struct if_nameindex, if_name);
    puts("");
    T(struct addrinfo);
    F(struct addrinfo, ai_flags); F(struct addrinfo, ai_family); F(struct addrinfo, ai_socktype); F(struct addrinfo, ai_protocol);
    F(struct addrinfo, ai_addrlen); F(struct addrinfo, ai_canonname); F(struct addrinfo, ai_addr); F(struct addrinfo, ai_next);
    puts("");
    T(struct hostent);
    F(struct hostent, h_name); F(struct hostent, h_aliases); F(struct hostent, h_addrtype); F(struct hostent, h_length);
    F(struct hostent, h_addr_list);
    puts("");
    T(struct servent);
    F(struct servent, s_name); F(struct servent, s_aliases); F(struct servent, s_port); F(struct servent, s_proto);
    puts("");
    T(struct protoent);
    F(struct protoent, p_name); F(struct protoent, p_aliases); F(struct protoent, p_proto);
    puts("");
    T(struct sockaddr_in);
    F(struct sockaddr_in, sin_len); F(struct sockaddr_in, sin_family); F(struct sockaddr_in, sin_port); F(struct sockaddr_in, sin_addr);
    F(struct sockaddr_in, sin_zero);
    puts("");
    T(struct sockaddr_in6);
    F(struct sockaddr_in6, sin6_len); F(struct sockaddr_in6, sin6_family); F(struct sockaddr_in6, sin6_port); F(struct sockaddr_in6, sin6_flowinfo);
    F(struct sockaddr_in6, sin6_addr); F(struct sockaddr_in6, sin6_scope_id);
    puts("");
    T(struct in_addr);
    F(struct in_addr, s_addr);
    puts("");
    T(struct in6_addr);
    T(struct ip_mreq);
    F(struct ip_mreq, imr_multiaddr); F(struct ip_mreq, imr_interface);
    puts("");
    T(struct ip_mreqn);
    F(struct ip_mreqn, imr_multiaddr); F(struct ip_mreqn, imr_address); F(struct ip_mreqn, imr_ifindex);
    puts("");
    T(struct ip_mreq_source);
    F(struct ip_mreq_source, imr_multiaddr); F(struct ip_mreq_source, imr_sourceaddr); F(struct ip_mreq_source, imr_interface);
    puts("");
    T(struct ipv6_mreq);
    F(struct ipv6_mreq, ipv6mr_multiaddr); F(struct ipv6_mreq, ipv6mr_interface);
    puts("");
    T(struct in_pktinfo);
    F(struct in_pktinfo, ipi_ifindex); F(struct in_pktinfo, ipi_spec_dst); F(struct in_pktinfo, ipi_addr);
    puts("");
    T(struct ip);
    F(struct ip, ip_tos); F(struct ip, ip_len); F(struct ip, ip_id); F(struct ip, ip_off);
    F(struct ip, ip_ttl); F(struct ip, ip_p); F(struct ip, ip_sum); F(struct ip, ip_src);
    F(struct ip, ip_dst);
    puts("");
    T(struct tcphdr);
    F(struct tcphdr, th_sport); F(struct tcphdr, th_dport); F(struct tcphdr, th_seq); F(struct tcphdr, th_ack);
    F(struct tcphdr, th_flags); F(struct tcphdr, th_win); F(struct tcphdr, th_sum); F(struct tcphdr, th_urp);
    puts("");
    T(struct udphdr);
    F(struct udphdr, uh_sport); F(struct udphdr, uh_dport); F(struct udphdr, uh_ulen); F(struct udphdr, uh_sum);
    puts("");
    T(os_unfair_lock);
    T(struct pollfd);
    F(struct pollfd, fd); F(struct pollfd, events); F(struct pollfd, revents);
    puts("");
    T(nfds_t);
    T(pthread_t);
    T(pthread_attr_t);
    T(pthread_mutex_t);
    T(pthread_mutexattr_t);
    T(pthread_cond_t);
    T(pthread_condattr_t);
    T(pthread_rwlock_t);
    T(pthread_rwlockattr_t);
    T(pthread_once_t);
    T(pthread_key_t);
    T(struct sched_param);
    F(struct sched_param, sched_priority);
    puts("");
    T(struct passwd);
    F(struct passwd, pw_name); F(struct passwd, pw_passwd); F(struct passwd, pw_uid); F(struct passwd, pw_gid);
    F(struct passwd, pw_change); F(struct passwd, pw_class); F(struct passwd, pw_gecos); F(struct passwd, pw_dir);
    F(struct passwd, pw_shell); F(struct passwd, pw_expire);
    puts("");
    T(jmp_buf);
    T(sigjmp_buf);
    T(struct sigaction);
    F(struct sigaction, sa_handler); F(struct sigaction, sa_mask); F(struct sigaction, sa_flags);
    puts("");
    T(siginfo_t);
    F(siginfo_t, si_signo); F(siginfo_t, si_errno); F(siginfo_t, si_code); F(siginfo_t, si_pid);
    F(siginfo_t, si_uid); F(siginfo_t, si_status); F(siginfo_t, si_addr); F(siginfo_t, si_value);
    F(siginfo_t, si_band);
    puts("");
    T(stack_t);
    F(stack_t, ss_sp); F(stack_t, ss_size); F(stack_t, ss_flags);
    puts("");
    T(sigset_t);
    T(int_fast8_t);
    T(int_fast16_t);
    T(int_fast32_t);
    T(int_fast64_t);
    T(uint_fast8_t);
    T(uint_fast16_t);
    T(uint_fast32_t);
    T(uint_fast64_t);
    T(int_least8_t);
    T(int_least16_t);
    T(int_least32_t);
    T(int_least64_t);
    T(intmax_t);
    T(uintptr_t);
    T(fpos_t);
    T(div_t);
    F(div_t, quot); F(div_t, rem);
    puts("");
    T(ldiv_t);
    F(ldiv_t, quot); F(ldiv_t, rem);
    puts("");
    T(struct statfs);
    F(struct statfs, f_bsize); F(struct statfs, f_iosize); F(struct statfs, f_blocks); F(struct statfs, f_bfree);
    F(struct statfs, f_bavail); F(struct statfs, f_files); F(struct statfs, f_ffree); F(struct statfs, f_fsid);
    F(struct statfs, f_owner); F(struct statfs, f_type); F(struct statfs, f_flags); F(struct statfs, f_fssubtype);
    F(struct statfs, f_fstypename); F(struct statfs, f_mntonname); F(struct statfs, f_mntfromname);
    puts("");
    T(struct rlimit);
    F(struct rlimit, rlim_cur); F(struct rlimit, rlim_max);
    puts("");
    T(struct rusage);
    F(struct rusage, ru_utime); F(struct rusage, ru_stime); F(struct rusage, ru_maxrss); F(struct rusage, ru_ixrss);
    F(struct rusage, ru_minflt); F(struct rusage, ru_majflt); F(struct rusage, ru_nvcsw); F(struct rusage, ru_nivcsw);
    puts("");
    T(fd_set);
    T(struct sockaddr);
    F(struct sockaddr, sa_len); F(struct sockaddr, sa_family); F(struct sockaddr, sa_data);
    puts("");
    T(struct sockaddr_storage);
    F(struct sockaddr_storage, ss_len); F(struct sockaddr_storage, ss_family);
    puts("");
    T(struct msghdr);
    F(struct msghdr, msg_name); F(struct msghdr, msg_namelen); F(struct msghdr, msg_iov); F(struct msghdr, msg_iovlen);
    F(struct msghdr, msg_control); F(struct msghdr, msg_controllen); F(struct msghdr, msg_flags);
    puts("");
    T(struct cmsghdr);
    F(struct cmsghdr, cmsg_len); F(struct cmsghdr, cmsg_level); F(struct cmsghdr, cmsg_type);
    puts("");
    T(struct linger);
    F(struct linger, l_onoff); F(struct linger, l_linger);
    puts("");
    T(struct stat);
    F(struct stat, st_dev); F(struct stat, st_mode); F(struct stat, st_nlink); F(struct stat, st_ino);
    F(struct stat, st_uid); F(struct stat, st_gid); F(struct stat, st_rdev); F(struct stat, st_atimespec);
    F(struct stat, st_mtimespec); F(struct stat, st_ctimespec); F(struct stat, st_birthtimespec); F(struct stat, st_size);
    F(struct stat, st_blocks); F(struct stat, st_blksize); F(struct stat, st_flags); F(struct stat, st_gen);
    puts("");
    T(struct statvfs);
    F(struct statvfs, f_bsize); F(struct statvfs, f_frsize); F(struct statvfs, f_blocks); F(struct statvfs, f_bfree);
    F(struct statvfs, f_bavail); F(struct statvfs, f_files); F(struct statvfs, f_ffree); F(struct statvfs, f_favail);
    F(struct statvfs, f_fsid); F(struct statvfs, f_flag); F(struct statvfs, f_namemax);
    puts("");
    T(struct timeval);
    F(struct timeval, tv_sec); F(struct timeval, tv_usec);
    puts("");
    T(struct timezone);
    F(struct timezone, tz_minuteswest); F(struct timezone, tz_dsttime);
    puts("");
    T(struct itimerval);
    F(struct itimerval, it_interval); F(struct itimerval, it_value);
    puts("");
    T(struct iovec);
    F(struct iovec, iov_base); F(struct iovec, iov_len);
    puts("");
    T(struct sockaddr_un);
    F(struct sockaddr_un, sun_len); F(struct sockaddr_un, sun_family); F(struct sockaddr_un, sun_path);
    puts("");
    T(struct utsname);
    F(struct utsname, sysname); F(struct utsname, nodename); F(struct utsname, release); F(struct utsname, version);
    F(struct utsname, machine);
    puts("");
    T(struct termios);
    F(struct termios, c_iflag); F(struct termios, c_oflag); F(struct termios, c_cflag); F(struct termios, c_lflag);
    F(struct termios, c_cc); F(struct termios, c_ispeed); F(struct termios, c_ospeed);
    puts("");
    T(struct winsize);
    F(struct winsize, ws_row); F(struct winsize, ws_col); F(struct winsize, ws_xpixel); F(struct winsize, ws_ypixel);
    puts("");
    T(struct tm);
    F(struct tm, tm_sec); F(struct tm, tm_min); F(struct tm, tm_hour); F(struct tm, tm_mday);
    F(struct tm, tm_mon); F(struct tm, tm_year); F(struct tm, tm_wday); F(struct tm, tm_yday);
    F(struct tm, tm_isdst); F(struct tm, tm_gmtoff); F(struct tm, tm_zone);
    puts("");
    T(struct timespec);
    F(struct timespec, tv_sec); F(struct timespec, tv_nsec);
    puts("");
    T(clockid_t);
    T(mbstate_t);
    T(wint_t);
    T(wchar_t);
    T(wctype_t);
    T(wctrans_t);
    T(dev_t);
    T(mode_t);
    T(nlink_t);
    T(ino_t);
    T(off_t);
    T(uid_t);
    T(gid_t);
    T(pid_t);
    T(id_t);
    T(size_t);
    T(ssize_t);
    T(time_t);
    T(suseconds_t);
    T(useconds_t);
    T(blkcnt_t);
    T(blksize_t);
    T(fsblkcnt_t);
    T(fsfilcnt_t);
    T(clock_t);
    T(socklen_t);
    T(key_t);
    T(u_char);
    T(u_short);
    T(u_int);
    T(u_long);
    T(u_int64_t);
    T(caddr_t);
    T(fixpt_t);
    T(segsz_t);
}
