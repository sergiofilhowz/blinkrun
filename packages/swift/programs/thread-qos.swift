import Darwin
var a = pthread_attr_t()
print(pthread_attr_init(&a))
var c = qos_class_t(0), less: Int32 = 9
print(pthread_attr_get_qos_class_np(&a, &c, &less), c.rawValue, less)
for (x, n) in [(QOS_CLASS_USER_INTERACTIVE, 0), (QOS_CLASS_UTILITY, -3), (QOS_CLASS_UTILITY, 1), (QOS_CLASS_UTILITY, -16), (qos_class_t(rawValue: 7), 0), (QOS_CLASS_UNSPECIFIED, 0), (QOS_CLASS_DEFAULT, -15)] as [(qos_class_t, Int32)] {
    let r = pthread_attr_set_qos_class_np(&a, x, n)
    let g = pthread_attr_get_qos_class_np(&a, &c, &less)
    print(r, g, c.rawValue, less)
}
print(pthread_set_qos_class_self_np(QOS_CLASS_UTILITY, -2), qos_class_self().rawValue)
print(pthread_set_qos_class_self_np(QOS_CLASS_UTILITY, 2), pthread_set_qos_class_self_np(qos_class_t(rawValue: 7), 0))

print(pthread_attr_setschedpolicy(&a, SCHED_RR), pthread_attr_get_qos_class_np(&a, &c, &less), c.rawValue)
pthread_attr_init(&a)
pthread_attr_set_qos_class_np(&a, QOS_CLASS_BACKGROUND, -4)
var t: pthread_t? = nil
pthread_create(&t, &a, { _ in
    var c = qos_class_t(0), less: Int32 = 9
    pthread_get_qos_class_np(pthread_self(), &c, &less)
    print("thread", qos_class_self().rawValue, c.rawValue, less)
    return nil
}, nil)
pthread_join(t!, nil)
pthread_create(&t, nil, { _ in
    var c = qos_class_t(0), less: Int32 = 9
    pthread_get_qos_class_np(pthread_self(), &c, &less)
    print("plain", qos_class_self().rawValue, c.rawValue, less)
    return nil
}, nil)
pthread_join(t!, nil)
pthread_attr_destroy(&a)
print(pthread_attr_set_qos_class_np(&a, QOS_CLASS_BACKGROUND, -4))
