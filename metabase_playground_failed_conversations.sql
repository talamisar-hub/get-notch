-- Phoenix Responder 4.1 vs 6.1 - failed playground conversations (sample)
-- NOTE: table/column names below are placeholders - I could not see the Metabase schema.
-- Easiest: open the saved question that produced the earlier 'query_result' export, click 'View the SQL',
-- and replace its WHERE with:  c.conversation_id IN (<ids below>)  (remove any date/Group filters).
SELECT
  c.conversation_id            AS "Conversation id",
  c.started_at                 AS "Started at",
  c.channel                    AS "Channel",          -- expect 'playground'
  c.policy_version             AS "Policy version",   -- 113 = 4.1, 114 = 6.1
  m.seq                        AS "Msg #",
  m.sender                     AS "Sender",           -- customer / roni / macro
  m.text                       AS "Text"
FROM conversations c
JOIN messages m ON m.conversation_id = c.conversation_id
WHERE c.conversation_id IN (
  -- 4.1: raw URL
  'bRcFYrmsVLTd6Y1Fpnhkk',  -- SAV-01
  'bRcgN8Cm7CQUW87qKLjMy',  -- HLT-05
  'bRcDnvgR9Ft54MdhkX6Y5',  -- TRV-09
  'bRcDVhky3eSBuJ8ocGvv3',  -- CAR-03
  'bRcFxcvMB9rDbdWZjpPmw',  -- SAV-06
  -- 4.1: masculine address
  'bRcgBtnkxoBsmC3zmukQ5',  -- APT-06
  'bRcDox5SCkWsWCYcAfMxe',  -- HLT-10
  'bRcgpeyLSjqERjaKWTwFW',  -- PEN-01
  'bRcDmh7gGFeSYpPPznL1L',  -- PEN-01
  'bRcD6FHxSwBzxqZN4k7UR',  -- HLT-01
  -- 4.1: format (! / dashes / long)
  'bRcghC9BZ4Az2pKVmHzkv',  -- GML-10
  'bRcD8Wug7MBGtyspVM56E',  -- LOAN-03
  'bRcgEYLcjiLqCvZhgVPMC',  -- PET-09
  'bRcg5XK3sfWJWfE1N5Uac',  -- SAV-02
  'bRcgoQua1kBJboxsDfaGs',  -- APT-05
  -- 4.1: opening (אשמח לסייע etc)
  'bRcDMASCp5m8qjdZRtrxw',  -- HLT-05
  'bRcDtNsYvxeYp2Lx42oJ2',  -- PEN-06
  'bRcgbMyzL1t9CReuV75kQ',  -- PEN-05
  'bRcgAEzngycoxPinTKot8',  -- APT-07
  'bRcgLXWvatvBB7pCgR7yx',  -- HLT-06
  -- 4.1: emoji
  'bRcDmQkFhXSV9rHYuVEZS',  -- PEN-08
  'bRcFUjibFyfjqNkCv2jqc',  -- LOAN-04
  'bRcgDHHqfRwn4GZfJo19i',  -- PEN-08
  'bRcDzRBkEuv1MRPxZDk3v',  -- CAR-04
  'bRcDKTVDNc4dthyx1aBE1',  -- APT-08
  -- 6.1: dry ending
  'bRcFQKC9Qy4HMbHSjCpvc',  -- TRV-07
  'bRcF9pcJJ9zxCiHwgArt7',  -- MOR-04
  'bRcFKxj89KbtkJm3iDLDb',  -- PEN-01
  'bRcD1aGSg2pkdFmifZgaP',  -- CAR-10
  'bRcFhRDSHNZfYG4GrDpNX',  -- HLT-06
  -- 6.1: dry answer
  'bRcfwasUPNkp1x25AtXnJ',  -- DIS-07
  'bRcFEup65mQNw5DKPHxAb',  -- GML-02
  'bRcdDUgvPxSCWX8sU5Lu2',  -- DIS-07
  'bRcFhs7FkGzxZpR4pV7GR',  -- TRV-01
  'bRcF3JXsrC9CJ4VuFeB4j',  -- DIS-01
  -- 6.1: format (long sentences)
  'bRcF1fZyCUuVQBUMY8H2o',  -- DIS-02
  'bRcFeu5Mw366qieA9QTpq',  -- APT-04
  'bRcdRDDt7mj5n3FxzwtsQ',  -- HLT-09
  'bRcFPeDSZhmhprjMYcZvP',  -- PEN-10
  'bRcdNXMxKNPuGeaTRHY15',  -- GML-04
  -- 6.1: emoji
  'bRcdDU1SxSm3QMzpqhV5M',  -- LOAN-09
  'bRcdmWG7cCYV8paUtKaDs',  -- SAV-04
  'bRcFgA7R4Ew1dZuLUotG7',  -- LIFE-09
  'bRcFooqsZ3XGtjFFVGZcy',  -- PET-09
  'bRcdJhSEzq8WePwXcBnz3',  -- MOR-08
  -- 6.1: officialese
  'bRcdDUieMns2zr4ffQBpu',  -- LOAN-03
  'bRcdnbH6ayaPCLV2MHqSH',  -- SAV-02
  'bRcFjw6aTQmJV2zNmRwvd',  -- PET-04
  'bRcdggTvVadxktSSTa5dz',  -- LOAN-06
  'bRcFDocX2L6gftnqsVxyn',  -- APT-10
  -- 6.1: opening (welcome msg)
  'bRcdDUMScavbUEJthnrb3',  -- DIS-05
  'bRcFmHSMGV5cB8SyeuTd5',  -- HLT-10
  'bRcdK6vgGUuCH7gcwSG1S',  -- SAV-08
  'bRcFHmanGYaYwUbSn349W',  -- PEN-08
  'bRcfwaqoqGwfkaAP3fBcj',  -- DIS-10
  -- 4.1: officialese
  'bRcDyJsEGkTWQnd9cnDHY',  -- PET-03
  'bRcD6UtB6yyCAi8djFM3P',  -- DIS-05
  'bRcDtoN59hj5xT9nmCVGz',  -- HLT-07
  'bRcDeSDqdckuLWZX2XtDB',  -- MOR-07
  'bRcDYyA59WSsXy9EQB5hh'  -- PET-07
)
ORDER BY c.conversation_id, m.seq;
