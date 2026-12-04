-- devises absentes de la liste ISO 4217
-- Dimension : validité
-- La liste ci-dessous est une COPIE DE TRAVAIL. Une devise signalée n'est pas forcément fausse :
-- vérifier chaque code signalé dans la liste officielle de l'ISO 4217 avant de conclure
-- (un code récemment retiré peut subsister dans les données).

WITH iso AS (
    SELECT unnest(string_split(
        'AED AFN ALL AMD ANG AOA ARS AUD AWG AZN BAM BBD BDT BGN BHD BIF BMD BND BOB BRL BSD BTN BWP '
        || 'BYN BZD CAD CDF CHF CLP CNY COP CRC CUP CVE CZK DJF DKK DOP DZD EGP ERN ETB EUR FJD FKP '
        || 'GBP GEL GHS GIP GMD GNF GTQ GYD HKD HNL HTG HUF IDR ILS INR IQD IRR ISK JMD JOD JPY KES '
        || 'KGS KHR KMF KPW KRW KWD KYD KZT LAK LBP LKR LRD LSL LYD MAD MDL MGA MKD MMK MNT MOP MRU '
        || 'MUR MVR MWK MXN MYR MZN NAD NGN NIO NOK NPR NZD OMR PAB PEN PGK PHP PKR PLN PYG QAR RON '
        || 'RSD RUB RWF SAR SBD SCR SDG SEK SGD SHP SLE SOS SRD SSP STN SVC SYP SZL THB TJS TMT TND '
        || 'TOP TRY TTD TWD TZS UAH UGX USD UYU UZS VES VND VUV WST XAF XCD XOF XPF YER ZAR ZMW ZWL '
        || 'XAU XAG XPD XPT', ' ')) AS code
)
SELECT FinInstrmGnlAttrbts_NtnlCcy AS devise, COUNT(*) AS n
FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name=true)
WHERE FinInstrmGnlAttrbts_NtnlCcy IS NOT NULL
  AND FinInstrmGnlAttrbts_NtnlCcy NOT IN (SELECT code FROM iso)
GROUP BY 1
ORDER BY n DESC;

-- Pour référence : les 10 devises les plus fréquentes
SELECT FinInstrmGnlAttrbts_NtnlCcy AS devise, COUNT(*) AS n
FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name=true)
GROUP BY 1
ORDER BY n DESC
LIMIT 10;
