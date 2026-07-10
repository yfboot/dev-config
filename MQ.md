## 1、MQ : 解耦，异步，削峰

## 2、幂等性就是保证数据唯一：消费者当需要消费一次然后插入一条数据的情况下，由于系统故障等，一条消息被消费了两次，只要保证数据库中一条数据就可以。

思路就是第一条消费插入后，第二次消费时，判断是否已经消费过了，若是直接扔了，这样保留一条数据。
有效的方式：（1）写数据库时，先根据主键查一下，如果这条数据有了就不要插入，直接update
(2)如果写redis,天然幂等性，直接使用 set 就可以
(3)如果不是上述两点，需要生产者发送每条数据携带一个业务唯一ID(类似订单ID，建唯一索引，而不是技术ID,比如自增主键不可以)，当消费者需要消费的时候，根据这个ID去 redis 中查询下，
如果没有消费，则处理，然后把id 写redis,如果消费过，不再处理,其实核心就是保证别重复处理相同的消息就可以。
代码示例

```java
@Transactional
public void consumeOrderMessage(OrderMessage msg) {
    try {
        Order order = new Order();
        order.setOrderNo(msg.getOrderNo()); // 设置业务唯一键
        order.setUserId(msg.getUserId());
        order.setAmount(msg.getAmount());
        
        // 执行插入
        orderMapper.insert(order); 
        
        // 正常提交事务，发送 MQ Ack
    } catch (DuplicateKeyException e) {
        // 捕获唯一键冲突异常
        log.warn("消息重复消费，订单已存在：{}", msg.getOrderNo());
        // 关键点：这里不要抛出异常，否则 MQ 会重试
        // 视为成功，提交事务，发送 MQ Ack
    } catch (Exception e) {
        // 其他异常（如网络抖动、死锁），抛出异常让 MQ 重试
        throw e;
    }
}
```

（4）如果业务没有天然唯一键：

A:生产者生成全局唯一ID，UUID或者雪花算法ID

数据库中增加唯一ID 字段并建立唯一索引

B: redis去重

消费前，先setinx ID 1(设置过期时间)，如果返回1，说明第一次来，消费执行业务逻辑，如果返回0，说明重复，直接Ack

【扩展】

MySQL中，处理唯一键冲突有几种SQL 写法：

（1）insert into ,逻辑清楚，代码捕获异常

（2）insert  ignore into , 如果冲突，MySQL 不报错，直接忽略，返回受影响行0，缺点：会屏蔽其他错误，调试难

（3）insert into ...on duplicate key update ,优点：如果冲突，可以更新某些字段，比如update\_time, 适用于幂等更新场景

## 3、消息传输的可靠性

RabbitMQ 提供了事务功能，channel.txSelect() -> 发送消息,没有被RabbitMQ 接收到->生产者异常报错->回滚事务 channel.txRollback()-> 重试发送消息；如果收到了消息 -> 提交事务 channel.txCommit()

示例代码

```java
try {
    // 通过工厂创建连接
    connection = factory.newConnection();
    // 获取通道
    channel = connection.createChannel();
    // 开启事务
    channel.txSelect();

    // 这里发送消息
    channel.basicPublish(exchange, routingKey, MessageProperties.PERSISTENT_TEXT_PLAIN, msg.getBytes());

    // 模拟出现异常
    int result = 1 / 0;

    // 提交事务
    channel.txCommit();
} catch (IOException | TimeoutException e) {
    // 捕捉异常，回滚事务
    channel.txRollback();
}
```

RabbitMQ 事务机制（同步的）会使吞吐量下来，耗性能

一般确保消息不丢，开启confirm 。生产者开启confirm ，每次写的消息会分配一个唯一ID,写入RabbitMQ 中，会回传一个 ack消息，说明这个消息OK了；如果没能处理这个消息，会回调一个nack 接口，告诉你消息接口失败，你可以重试。可以在内存里维护每个消息id 的状态，如果超时没接收这个消息的回调，可以接着重发

**事务是同步的，confirm是异步的**   事务提交后会阻塞，confirm 发送个消息还可以发送下一个，RabbitMQ 接收后异步回调你的一个接口通知消息接受到了

客户端实现生产者confirm 3种方式

（1）普通confirm，发送一条，调用waitForConfirms(),等待服务器confirm，如果服务器返回 false 或者一段时间内没有返回，客户端进行消息重发

（2）批量confirm ,每发一批消息后。调用同样的方法，等待服务器端confirm

（3）异步confirm,提供一个回调方法

## 4、Rabbit MQ 丢了数据

持久化到磁盘，挂了之后会自动读取之前存储的数据。必须同时设置下面两项

（1）创建queue 时设置持久化，\*\* 不会持久化queue里的数据 \*\*

（2）发送消息时，将消息的deliveryMode 设置2，这是将消息设置为持久化。

## 5、消费端丢数据

场景：消息刚消费到，还没处理，结果进程挂了，rabbitMQ 重启后，MQ 认为你消费了，造成数据丢失

解决方式： 关闭RabbitMQ 的自动ack  ，通过一个 api来调用，代码中确认处理完时，手动 ack 下。消费者可以指定noAck=false ，RabbitMQ 会等待消费者显式发回ack 信息，才从内存磁盘中移除消息
