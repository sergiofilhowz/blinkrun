#pragma once
#include <_types.h>
#include <machine/endian.h>
typedef uint32_t tcp_seq;
struct tcphdr {
    unsigned short th_sport;
    unsigned short th_dport;
    tcp_seq th_seq;
    tcp_seq th_ack;
    unsigned int th_x2 : 4, th_off : 4;
    unsigned char th_flags;
    unsigned short th_win;
    unsigned short th_sum;
    unsigned short th_urp;
};
#define TH_FIN 0x01
#define TH_SYN 0x02
#define TH_RST 0x04
#define TH_PUSH 0x08
#define TH_ACK 0x10
#define TH_URG 0x20
#define TH_ECE 0x40
#define TH_CWR 0x80
#define TCP_NODELAY 0x01
#define TCP_MAXSEG 0x02
#define TCP_NOPUSH 0x04
#define TCP_NOOPT 0x08
#define TCP_KEEPALIVE 0x10
#define TCP_CONNECTIONTIMEOUT 0x20
#define TCP_RXT_CONNDROPTIME 0x80
#define TCP_RXT_FINDROP 0x100
#define TCP_KEEPINTVL 0x101
#define TCP_KEEPCNT 0x102
#define TCP_SENDMOREACKS 0x103
#define TCP_ENABLE_ECN 0x104
#define TCP_FASTOPEN 0x105
#define TCP_CONNECTION_INFO 0x106
#define TCP_NOTSENT_LOWAT 0x201
struct tcp_connection_info {
    uint8_t tcpi_state;
    uint8_t tcpi_snd_wscale;
    uint8_t tcpi_rcv_wscale;
    uint8_t __pad1;
    uint32_t tcpi_options;
#define TCPCI_OPT_TIMESTAMPS 0x00000001
#define TCPCI_OPT_SACK 0x00000002
#define TCPCI_OPT_WSCALE 0x00000004
#define TCPCI_OPT_ECN 0x00000008
    uint32_t tcpi_flags;
#define TCPCI_FLAG_LOSSRECOVERY 0x00000001
#define TCPCI_FLAG_REORDERING_DETECTED 0x00000002
    uint32_t tcpi_rto;
    uint32_t tcpi_maxseg;
    uint32_t tcpi_snd_ssthresh;
    uint32_t tcpi_snd_cwnd;
    uint32_t tcpi_snd_wnd;
    uint32_t tcpi_snd_sbbytes;
    uint32_t tcpi_rcv_wnd;
    uint32_t tcpi_rttcur;
    uint32_t tcpi_srtt;
    uint32_t tcpi_rttvar;
    uint32_t tcpi_tfo_cookie_req : 1, tcpi_tfo_cookie_rcv : 1, tcpi_tfo_syn_loss : 1,
        tcpi_tfo_syn_data_sent : 1, tcpi_tfo_syn_data_acked : 1, tcpi_tfo_syn_data_rcv : 1,
        tcpi_tfo_cookie_req_rcv : 1, tcpi_tfo_cookie_sent : 1, tcpi_tfo_cookie_invalid : 1,
        tcpi_tfo_cookie_wrong : 1, tcpi_tfo_no_cookie_rcv : 1, tcpi_tfo_heuristics_disable : 1,
        tcpi_tfo_send_blackhole : 1, tcpi_tfo_recv_blackhole : 1, tcpi_tfo_onebyte_proxy : 1,
        __pad2 : 17;
    uint64_t tcpi_txpackets __attribute__((aligned(8)));
    uint64_t tcpi_txbytes;
    uint64_t tcpi_txretransmitbytes;
    uint64_t tcpi_rxpackets;
    uint64_t tcpi_rxbytes;
    uint64_t tcpi_rxoutoforderbytes;
    uint64_t tcpi_txretransmitpackets;
};
#define TH_AE 0x100
#define TH_ACE (TH_AE|TH_CWR|TH_ECE)
#define TCPOPT_EOL 0
#define TCPOLEN_EOL 1
#define TCPOPT_NOP 1
#define TCPOLEN_NOP 1
#define TCPOPT_MAXSEG 2
#define TCPOLEN_MAXSEG 4
#define TCPOPT_WINDOW 3
#define TCPOLEN_WINDOW 3
#define TCPOPT_SACK_PERMITTED 4
#define TCPOLEN_SACK_PERMITTED 2
#define TCPOPT_SACK 5
#define TCPOLEN_SACK 8
#define TCPOPT_TIMESTAMP 8
#define TCPOLEN_TIMESTAMP 10
#define TCPOLEN_TSTAMP_APPA (TCPOLEN_TIMESTAMP+2)
#define MAX_TCPOPTLEN 40
#define TCP_MSS 512
#define TCP_MINMSS 216
#define TCP6_MSS 1024
#define TCP_MAXWIN 65535
#define TCP_MAX_WINSHIFT 14
#define TCP_MAXHLEN (0xf<<2)
#define PERSIST_TIMEOUT 0x40
