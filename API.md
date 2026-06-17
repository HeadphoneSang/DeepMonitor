# 查询账户余额

## 接口说明

用于查询当前 DeepSeek API 账户余额信息，包括总余额、充值余额和赠送余额。

---

## 请求信息

### 请求地址

```http
GET https://api.deepseek.com/user/balance
```

### 请求方法

```http
GET
```

### 认证方式

使用 Bearer Token 认证。

---

## 请求头

| Header        | 类型     | 必填 | 说明                           |
| ------------- | ------ | -- | ---------------------------- |
| Authorization | string | 是  | Bearer Token                 |
| Accept        | string | 否  | 返回数据格式，推荐 `application/json` |

### 示例

```http
Authorization: Bearer sk-xxxxxxxxxxxxxxxx
Accept: application/json
```

---

## 请求参数

无。

---

## 请求示例

### cURL

```bash
curl --request GET \
  --url https://api.deepseek.com/user/balance \
  --header "Authorization: Bearer sk-xxxxxxxxxxxxxxxx" \
  --header "Accept: application/json"
```

### Python

```python
import requests

api_key = "sk-xxxxxxxxxxxxxxxx"

response = requests.get(
    "https://api.deepseek.com/user/balance",
    headers={
        "Authorization": f"Bearer {api_key}",
        "Accept": "application/json"
    }
)

print(response.json())
```

---

## 响应参数

| 字段            | 类型      | 说明       |
| ------------- | ------- | -------- |
| is_available  | boolean | 当前账户是否可用 |
| balance_infos | array   | 余额信息列表   |

### balance_infos

| 字段                | 类型     | 说明   |
| ----------------- | ------ | ---- |
| currency          | string | 货币单位 |
| total_balance     | string | 总余额  |
| granted_balance   | string | 赠送余额 |
| topped_up_balance | string | 充值余额 |

---

## 响应示例

```json
{
  "is_available": true,
  "balance_infos": [
    {
      "currency": "USD",
      "total_balance": "12.34",
      "granted_balance": "2.00",
      "topped_up_balance": "10.34"
    }
  ]
}
```

---

## 错误码

| HTTP状态码 | 说明                  |
| ------- | ------------------- |
| 200     | 请求成功                |
| 401     | API Key 无效或未授权      |
| 403     | 请求被拒绝（权限不足、IP限制或风控） |
| 429     | 请求频率过高              |
| 500     | 服务器内部错误             |

---

## 注意事项

1. 余额金额通常以美元（USD）为单位。
2. 查询余额接口不会产生 Token 消耗。
3. 建议定时查询并设置余额告警阈值，避免服务因余额耗尽而中断。
4. 请妥善保管 API Key，不要在客户端代码中明文暴露。
5. 当返回 403 时，需检查 API Key、请求头、请求来源 IP 及网络环境。